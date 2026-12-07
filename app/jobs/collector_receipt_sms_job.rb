# Sends the customer an SMS receipt. Runs in the background so the M-Pesa callback answers fast.
class CollectorReceiptSmsJob < ApplicationJob
  queue_as :default

  def perform(transaction_id)
    tx = ActsAsTenant.without_tenant { CollectorTransaction.find_by(id: transaction_id) }
    return unless tx

    account = Account.find_by(id: tx.account_id)
    ActsAsTenant.with_tenant(account) do
      customer = tx.collector_customer
      return if customer.nil? || customer.phone.blank?

      message = "#{account.company_name}: KSh #{tx.gross.to_i} received (ref #{tx.reference}). " \
                "Bags paid: #{customer.packs_paid}. Account #{customer.account_code}. Thank you."
      deliver(customer.phone, message)
    end
  end

  private

  def deliver(phone, message)
    api_key    = ENV["TEXT_SMS_API_KEY"]
    partner_id = ENV["TEXTSMS_PARTNER_ID"]
    return Rails.logger.warn("CollectorReceiptSmsJob: TextSMS credentials missing") if api_key.blank? || partner_id.blank?

    mobile = "254#{phone.to_s.gsub(/\D/, '').sub(/\A(254|0)/, '')}"
    uri = URI("https://sms.textsms.co.ke/api/services/sendsms")
    uri.query = URI.encode_www_form(
      apikey: api_key, message: message, mobile: mobile,
      partnerID: partner_id, shortcode: ENV.fetch("COLLECTOR_SMS_SENDER", "TextSms")
    )

    res = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 10) do |http|
      http.request(Net::HTTP::Get.new(uri))
    end
    Rails.logger.info "Collector receipt SMS to #{mobile}: #{res.code}"
  rescue StandardError => e
    Rails.logger.error "CollectorReceiptSmsJob failed: #{e.message}"
  end
end