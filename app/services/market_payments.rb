# ---------- app/services/market_payments.rb ----------
# Real M-Pesa (Safaricom Daraja) STK push for marketplace listings.
#
# ENV you need (reuse the same ones your ISP / SMS-credit payments already use if you have them):
#   MPESA_ENV                  sandbox | production
#   MPESA_CONSUMER_KEY         from your Daraja app
#   MPESA_CONSUMER_SECRET
#   MPESA_SHORTCODE            your paybill (or till) number
#   MPESA_PASSKEY              Lipa na M-Pesa online passkey for that shortcode
#   MPESA_TRANSACTION_TYPE     optional, CustomerPayBillOnline (default) or CustomerBuyGoodsOnline for a till
#   MARKET_CALLBACK_URL        https://YOUR-API-DOMAIN/api/market/payment_callback?t=SOME_LONG_RANDOM_STRING
#   MARKET_CALLBACK_TOKEN      the same SOME_LONG_RANDOM_STRING (the callback is refused without it)
require 'net/http'
require 'json'
require 'base64'

class MarketPayments
  class Error < StandardError; end

  # Sends the "enter your PIN" prompt to the buyer's phone and records a pending payment.
  def self.request_stk(listing:, phone:, billing:, days:)
    msisdn = normalize_phone(phone)
    raise Error, 'Enter a valid Safaricom number, for example 0712 345 678' unless msisdn

    amount = MarketListing.amount_for(billing, days)
    raise Error, 'Invalid amount' unless amount.to_i.positive?

    ts = timestamp
    res = post('/mpesa/stkpush/v1/processrequest', base_body(ts).merge(
      TransactionType: ENV.fetch('MPESA_TRANSACTION_TYPE', 'CustomerPayBillOnline'),
      Amount: amount.to_i,
      PartyA: msisdn,
      PartyB: shortcode,
      PhoneNumber: msisdn,
      CallBackURL: ENV.fetch('MARKET_CALLBACK_URL'),
      AccountReference: "MKT#{listing.id}"[0, 12],
      TransactionDesc: 'TakaCollect'
    ))

    unless res['ResponseCode'].to_s == '0' && res['CheckoutRequestID'].present?
      Rails.logger.error "STK push refused: #{res.inspect}"
      raise Error, 'M-Pesa could not send the payment request. Check the number and try again.'
    end

    MarketPayment.create!(
      market_listing: listing, market_buyer: listing.market_buyer, amount: amount, billing: billing, days: days,
      phone: msisdn, status: 'pending', source: 'mpesa',
      checkout_request_id: res['CheckoutRequestID'], merchant_request_id: res['MerchantRequestID']
    )
  rescue KeyError => e
    Rails.logger.error "M-Pesa is not configured: #{e.message}"
    raise Error, 'Payments are temporarily unavailable. Please try again later.'
  end

  # Safaricom calls us when the buyer enters (or cancels) the PIN.
  def self.handle_callback(payload)
    cb = payload.dig('Body', 'stkCallback')
    return unless cb

    payment = MarketPayment.find_by(checkout_request_id: cb['CheckoutRequestID'])
    return unless payment

    if cb['ResultCode'].to_i.zero?
      items = Array(cb.dig('CallbackMetadata', 'Item')).to_h { |i| [i['Name'], i['Value']] }
      receipt = items['MpesaReceiptNumber'].to_s
      paid = items['Amount'].to_d

      if payment.status == 'completed'
        # the status check may have confirmed it first without a receipt number, fill it in now
        if payment.mpesa_receipt.to_s.start_with?('QUERY-') && receipt.present?
          payment.update!(mpesa_receipt: receipt)
          payment.market_listing.update_columns(payment_reference: receipt)
        end
        return
      end

      if paid < payment.amount
        Rails.logger.error "Market payment #{payment.id}: paid #{paid}, expected #{payment.amount}"
        payment.update!(status: 'failed', result_desc: "Amount paid (#{paid}) was less than #{payment.amount}")
        return
      end
      complete!(payment, receipt)
    elsif payment.status == 'pending'
      payment.update!(status: cb['ResultCode'].to_i == 1032 ? 'cancelled' : 'failed', result_desc: cb['ResultDesc'])
    end
  end

  # Safety net if the callback never reaches us: ask Safaricom directly.
  def self.refresh(payment)
    return unless payment.status == 'pending'
    res = post('/mpesa/stkpushquery/v1/query', base_body(timestamp).merge(CheckoutRequestID: payment.checkout_request_id))
    return unless res.key?('ResultCode')   # still being processed

    code = res['ResultCode'].to_i
    if code.zero?
      complete!(payment, "QUERY-#{payment.checkout_request_id.to_s[-8..]}")
    else
      payment.update!(status: code == 1032 ? 'cancelled' : 'failed', result_desc: res['ResultDesc'])
    end
  rescue StandardError => e
    Rails.logger.warn "STK query failed for payment #{payment.id}: #{e.message}"
  end

  def self.complete!(payment, receipt)
    payment.with_lock do
      return unless payment.status == 'pending'
      payment.update!(status: 'completed', mpesa_receipt: receipt, paid_at: Time.current, result_desc: 'Paid')
      payment.market_listing.apply_payment!(payment)
    end
  end

  # ---- helpers ----
  def self.normalize_phone(raw)
    d = raw.to_s.gsub(/\D/, '')
    d = "254#{d[1..]}" if d.start_with?('0')
    d = "254#{d}" if d.length == 9
    d.match?(/\A254[17]\d{8}\z/) ? d : nil
  end

  def self.shortcode = ENV.fetch('MPESA_SHORTCODE')
  def self.timestamp = Time.now.getlocal('+03:00').strftime('%Y%m%d%H%M%S')

  def self.base_body(ts)
    pass = Base64.strict_encode64("#{shortcode}#{ENV.fetch('MPESA_PASSKEY')}#{ts}")
    { BusinessShortCode: shortcode, Password: pass, Timestamp: ts }
  end

  def self.base_url
    ENV.fetch('MPESA_ENV', 'sandbox') == 'production' ? 'https://api.safaricom.co.ke' : 'https://sandbox.safaricom.co.ke'
  end

  def self.token
    Rails.cache.fetch('market_mpesa_token', expires_in: 50.minutes) do
      uri = URI("#{base_url}/oauth/v1/generate?grant_type=client_credentials")
      req = Net::HTTP::Get.new(uri)
      req.basic_auth(ENV.fetch('MPESA_CONSUMER_KEY'), ENV.fetch('MPESA_CONSUMER_SECRET'))
      body = JSON.parse(http(uri).request(req).body) rescue {}
      body['access_token'] || raise(Error, 'M-Pesa login failed. Check MPESA_CONSUMER_KEY and MPESA_CONSUMER_SECRET.')
    end
  end

  def self.post(path, body)
    uri = URI("#{base_url}#{path}")
    req = Net::HTTP::Post.new(uri, 'Content-Type' => 'application/json', 'Authorization' => "Bearer #{token}")
    req.body = body.to_json
    JSON.parse(http(uri).request(req).body.to_s)
  rescue JSON::ParserError
    {}
  rescue Timeout::Error, SocketError, Errno::ECONNREFUSED, Errno::ECONNRESET
    raise Error, 'Could not reach M-Pesa. Please try again in a moment.'
  end

  def self.http(uri)
    Net::HTTP.new(uri.host, uri.port).tap do |h|
      h.use_ssl = true
      h.open_timeout = 10
      h.read_timeout = 25
    end
  end
end