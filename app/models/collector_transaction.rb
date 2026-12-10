class CollectorTransaction < ApplicationRecord
  acts_as_tenant(:account, require_tenant: true)

  PAYBILL        = ENV.fetch("COLLECTOR_PAYBILL", "4007893")
  MONTHLY_FEE    = BigDecimal("200")  # KSh flat per customer per month, however many bags they get
  PACK_PRICE     = MONTHLY_FEE        # temporary alias, delete once grep finds no uses
  FEE_RATE       = BigDecimal("0.02") # platform fee 2% (only on money that came through the paybill)
  MIN_WITHDRAWAL = BigDecimal("100")
  # set this to what your B2C shortcode allows
  DAILY_WITHDRAWAL_LIMIT = BigDecimal(ENV.fetch("COLLECTOR_DAILY_WITHDRAWAL_LIMIT", "150000"))
  ZONE           = "Africa/Nairobi"
  LOCAL_TS       = "(collector_transactions.created_at AT TIME ZONE 'UTC' AT TIME ZONE '#{ZONE}')".freeze

  class InvalidAmount < StandardError; end

  belongs_to :collector_customer, optional: true
  belongs_to :collector_building, optional: true

  validates :kind, inclusion: { in: %w[payment withdrawal] }
  validates :status, inclusion: { in: %w[completed pending failed] }
  validates :source, inclusion: { in: %w[mpesa_paybill cash manual] }
  validates :label, presence: true

  # What the collector can withdraw. ONLY money that really came through the paybill (net of fee)
  # minus withdrawals that are pending or paid. Cash and manual payments are excluded here
  # explicitly, so they can never be withdrawn even if a row had a net amount by mistake.
  # Failed withdrawals are not subtracted, so a failed payout refunds itself.
  def self.balance
    where(kind: "payment", status: "completed", source: "mpesa_paybill").sum(:net) -
      where(kind: "withdrawal", status: %w[pending completed]).sum(:net)
  end

  def self.parse_amount(raw)
    amount = BigDecimal(raw.to_s)
    raise InvalidAmount, "Amount must be more than 0" unless amount.positive?

    amount
  rescue ArgumentError
    raise InvalidAmount, "Enter a valid amount"
  end

  # Customer paid. source "mpesa_paybill" credits the wallet (minus 3%), "cash" does not touch the wallet.
  def self.record_payment(customer, amount:, source:, reference: nil, phone: nil, paid_at: nil)
    amount = parse_amount(amount)

    building = customer.collector_building
    on_wallet = source == "mpesa_paybill"
    fee = on_wallet ? (amount * FEE_RATE).round(2) : BigDecimal("0")
    net = on_wallet ? amount - fee : BigDecimal("0")

    create!(
      collector_customer: customer, collector_building_id: customer.collector_building_id,
      customer_name: customer.name, building_name: building&.name, unit: customer.unit,
      account_code: customer.account_code,
      kind: "payment", status: "completed", source: source,
      label: "#{customer.name} · Unit #{customer.unit}", reference: reference, phone: phone,
      gross: amount, fee: fee, net: net,
      created_at: paid_at || Time.current
    )
  end

  # Checks everything under a lock on the company's account row, then saves a PENDING withdrawal
  # (the money is held immediately). The payout itself is sent afterwards by CollectorPayoutService.
  # The amount is checked against the server's own balance, never against anything the browser sends.
  def self.request_withdrawal(phone:, amount: nil, ip: nil)
    account = ActsAsTenant.current_tenant

    account.with_lock do
      raise InvalidAmount, "Your account is not active. Please contact support." unless account.status == "active"
      raise InvalidAmount, "Your payout phone number is missing." if phone.blank?

      if where(kind: "withdrawal", status: "pending").exists?
        raise InvalidAmount, "A withdrawal is still being processed. Please wait for it to finish."
      end

      available = balance
      amount = amount.present? ? parse_amount(amount) : available.floor

      raise InvalidAmount, "Enter a whole number of shillings" unless amount == amount.floor
      raise InvalidAmount, "Minimum withdrawal is KSh #{MIN_WITHDRAWAL.to_i}" if amount < MIN_WITHDRAWAL
      raise InvalidAmount, "You only have KSh #{available.floor} available" if amount > available

      today = where(kind: "withdrawal", status: %w[pending completed], created_at: Time.find_zone(ZONE).now.all_day).sum(:net)
      if today + amount > DAILY_WITHDRAWAL_LIMIT
        left = [DAILY_WITHDRAWAL_LIMIT - today, 0].max.to_i
        raise InvalidAmount, "Daily withdrawal limit reached. You can withdraw KSh #{left} more today."
      end

      create!(kind: "withdrawal", status: "pending", source: "manual", label: "Withdrawal to #{phone}",
              phone: phone, net: amount, request_ip: ip, conversation_id: SecureRandom.uuid)
    end
  end

  # A withdrawal can only leave "pending" once. Later or repeated callbacks change nothing.
  def self.complete_withdrawal!(tx, receipt:)
    tx.with_lock do
      tx.update!(status: "completed", reference: receipt, completed_at: Time.current) if tx.status == "pending"
    end
  end

  def self.fail_withdrawal!(tx, reason)
    tx.with_lock do
      tx.update!(status: "failed", failure_reason: reason.to_s.first(250)) if tx.status == "pending"
    end
  end

  # secret that only we can produce for a given withdrawal: goes into the callback URLs
  def self.callback_token(conversation_id)
    OpenSSL::HMAC.hexdigest("SHA256", Rails.application.secret_key_base, "b2c:#{conversation_id}")
  end

  def as_row
    local = created_at.in_time_zone(ZONE)
    {
      id: id, type: kind, status: status, source: source, label: label, reference: reference,
      customer: customer_name, building: building_name, unit: unit, accountCode: account_code, phone: phone,
      gross: gross.to_f, fee: fee.to_f, net: net.to_f, note: failure_reason,
      date: local.strftime("%d %b %Y"), clock: local.strftime("%H:%M")
    }
  end
end


