# Handles a paybill (C2B) confirmation whose account number looks like TK1042.
class CollectorPaymentService
  PATTERN = /\ATK\d{3,}\z/

  class << self
    # true when this payment belongs to TakaPick and not to an ISP subscriber
    def collector_reference?(bill_ref)
      code = bill_ref.to_s.strip.upcase
      return false unless code.match?(PATTERN)

      ActsAsTenant.without_tenant do
        CollectorCustomer.exists?(account_code: code) || !Subscriber.exists?(ref_no: bill_ref.to_s.strip)
      end
    end

    # returns :recorded, :duplicate, :unmatched or :error (the callback always answers 200 to Safaricom)
    def handle_callback(data)
      reference = data["TransID"].to_s
      code      = data["BillRefNumber"].to_s.strip.upcase
      amount    = BigDecimal(data["TransAmount"].to_s)

      customer = ActsAsTenant.without_tenant { CollectorCustomer.find_by(account_code: code) }
      return park_unmatched(data, code, amount) unless customer

      tx = nil
      ActsAsTenant.with_tenant(customer.account) do
        next if CollectorTransaction.exists?(reference: reference) # Safaricom retries callbacks

        tx = CollectorTransaction.record_payment(
          customer, amount: amount, source: "mpesa_paybill", reference: reference,
          phone: data["MSISDN"], paid_at: parse_time(data["TransTime"])
        )
      end
      return :duplicate unless tx

      CollectorReceiptSmsJob.perform_later(tx.id)
      :recorded
    rescue ActiveRecord::RecordNotUnique
      :duplicate
    rescue StandardError => e
      Rails.logger.error "CollectorPaymentService failed: #{e.class} #{e.message} data=#{data.inspect}"
      :error
    end

    private

    def park_unmatched(data, code, amount)
      CollectorUnmatchedPayment.find_or_create_by!(reference: data["TransID"].to_s) do |p|
        p.bill_ref   = code
        p.amount     = amount
        p.phone      = data["MSISDN"]
        p.payer_name = data["FirstName"]
        p.paid_at    = parse_time(data["TransTime"])
      end
      Rails.logger.warn "Collector payment with unknown account #{code.inspect}, parked as unmatched"
      :unmatched
    end

    def parse_time(raw)
      Time.find_zone("Nairobi").strptime(raw.to_s, "%Y%m%d%H%M%S")
    rescue ArgumentError
      Time.current
    end
  end
end