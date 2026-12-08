# Sends one B2C payout for a pending withdrawal. It only reports what happened to the REQUEST:
#   :accepted -> Safaricom took it, the real result arrives later on the callback URL
#   :rejected -> money was definitely not sent, safe to release the held funds
#   :unknown  -> we do not know (timeout after sending). Leave it pending and do NOT retry.
class CollectorPayoutService
  Result = Struct.new(:state, :error)

  REQUIRED_ENV = %w[CONSUMER_KEY CONSUMER_SECRET B2C_SHORTCODE API_INITIATOR_USERNAME
                    B2C_API_INITIATOR_PASSWORD COLLECTOR_CALLBACK_BASE].freeze

  def self.call(tx) = new(tx).call

  def initialize(tx)
    @tx = tx
  end

  def call
    missing = REQUIRED_ENV.reject { |k| ENV[k].present? }
    if missing.any?
      Rails.logger.error "CollectorPayoutService: missing ENV #{missing.join(', ')}"
      return Result.new(:rejected, "Withdrawals are temporarily unavailable. Please contact support.")
    end

    token = access_token
    return Result.new(:rejected, "Could not reach M-Pesa. Please try again.") unless token

    response = RestClient::Request.execute(
      method: :post, url: "#{base}/mpesa/b2c/v1/paymentrequest",
      payload: payload.to_json,
      headers: { content_type: :json, Authorization: "Bearer #{token}" },
      timeout: 30, open_timeout: 10
    )
    parsed = JSON.parse(response.body)

    if parsed["ResponseCode"].to_s == "0"
      Result.new(:accepted, nil)
    else
      Rails.logger.warn "B2C rejected #{@tx.id}: #{parsed}"
      Result.new(:rejected, parsed["ResponseDescription"].presence || "M-Pesa declined the request.")
    end
  rescue RestClient::Exceptions::OpenTimeout, Errno::ECONNREFUSED, Errno::EHOSTUNREACH, SocketError => e
    Rails.logger.error "B2C could not connect (#{@tx.id}): #{e.message}"
    Result.new(:rejected, "Could not reach M-Pesa. Please try again.")
  rescue RestClient::Exceptions::Timeout => e
    Rails.logger.error "B2C no answer (#{@tx.id}): #{e.message}"
    Result.new(:unknown, nil)
  rescue RestClient::ExceptionWithResponse => e
    Rails.logger.error "B2C HTTP #{e.http_code} (#{@tx.id}): #{e.response&.body}"
    if e.http_code.to_i.between?(400, 499)
      Result.new(:rejected, "M-Pesa declined the request.")
    else
      Result.new(:unknown, nil)
    end
  rescue StandardError => e
    Rails.logger.error "B2C unexpected error (#{@tx.id}): #{e.class} #{e.message}"
    Result.new(:unknown, nil)
  end

  private

  def base = ENV.fetch("MPESA_BASE_URL", "https://api.safaricom.co.ke")

  def payload
    token = CollectorTransaction.callback_token(@tx.conversation_id)
    host = ENV["COLLECTOR_CALLBACK_BASE"].to_s.chomp("/")
    {
      OriginatorConversationID: @tx.conversation_id,
      InitiatorName: ENV["API_INITIATOR_USERNAME"],
      SecurityCredential: ENV["B2C_API_INITIATOR_PASSWORD"],
      CommandID: "BusinessPayment",
      Amount: @tx.net.to_i,
      PartyA: ENV["B2C_SHORTCODE"],
      PartyB: format_phone(@tx.phone),
      Remarks: "TakaCollect wallet withdrawal",
      QueueTimeOutURL: "#{host}/api/collector/b2c/timeout/#{token}",
      ResultURL: "#{host}/api/collector/b2c/result/#{token}",
      Occassion: "CollectorWithdrawal"
    }
  end

  def access_token
    basic = Base64.strict_encode64("#{ENV['CONSUMER_KEY']}:#{ENV['CONSUMER_SECRET']}")
    response = RestClient::Request.execute(
      method: :get, url: "#{base}/oauth/v1/generate?grant_type=client_credentials",
      headers: { Authorization: "Basic #{basic}" }, timeout: 15, open_timeout: 10
    )
    JSON.parse(response.body)["access_token"]
  rescue StandardError => e
    Rails.logger.error "B2C token error: #{e.class} #{e.message}"
    nil
  end

  def format_phone(phone)
    digits = phone.to_s.strip.gsub(/\D/, "")
    case digits
    when /\A0\d{9}\z/ then digits.sub(/\A0/, "254")
    when /\A7\d{8}\z/, /\A1\d{8}\z/ then "254#{digits}"
    else digits
    end
  end
end