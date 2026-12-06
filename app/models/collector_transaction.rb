class CollectorTransaction < ApplicationRecord
  acts_as_tenant(:account, require_tenant: true)

  PAYBILL        = ENV.fetch("COLLECTOR_PAYBILL", "4007893")
  PACK_PRICE     = BigDecimal("200")  # KSh per bag pack
  FEE_RATE       = BigDecimal("0.03") # platform fee 3% (only on money that came through the paybill)
  MIN_WITHDRAWAL = BigDecimal("100")
  ZONE           = "Africa/Nairobi"
  # created_at converted to Nairobi time, used to group by day / month in SQL
  LOCAL_TS       = "(collector_transactions.created_at AT TIME ZONE 'UTC' AT TIME ZONE '#{ZONE}')".freeze

  class InvalidAmount < StandardError; end

  belongs_to :collector_customer, optional: true
  belongs_to :collector_building, optional: true

  validates :kind, inclusion: { in: %w[payment withdrawal] }
  validates :status, inclusion: { in: %w[completed pending failed] }
  validates :source, inclusion: { in: %w[mpesa_paybill cash manual] }
  validates :label, presence: true

  # What the collector can withdraw: paybill money (net of fee) minus withdrawals that are pending or paid.
  # Cash payments have net 0, so they never enter the wallet.
  def self.balance
    where(kind: "payment", status: "completed").sum(:net) -
      where(kind: "withdrawal", status: %w[pending completed]).sum(:net)
  end

  def self.parse_amount(raw)
    amount = BigDecimal(raw.to_s)
    raise InvalidAmount, "Amount must be more than 0" unless amount.positive?

    amount
  rescue ArgumentError
    raise InvalidAmount, "Enter a valid amount"
  end

  # Customer paid. source "mpesa_paybill" credits the wallet (minus 3%), "cash" only updates their bags.
  # Overpayments and part-payments are kept as customer credit, so 100 + 100 = 1 pack.
  def self.record_payment(customer, amount:, source:, reference: nil, phone: nil, paid_at: nil)
    amount = parse_amount(amount)

    ActsAsTenant.current_tenant.with_lock do
      customer.lock!
      building = customer.collector_building
      on_wallet = source == "mpesa_paybill"
      fee = on_wallet ? (amount * FEE_RATE).round(2) : BigDecimal("0")
      net = on_wallet ? amount - fee : BigDecimal("0")

      total = customer.credit + amount
      packs = (total / PACK_PRICE).floor

      tx = create!(
        collector_customer: customer, collector_building_id: customer.collector_building_id,
        customer_name: customer.name, building_name: building&.name, unit: customer.unit,
        account_code: customer.account_code,
        kind: "payment", status: "completed", source: source,
        label: "#{customer.name} · Unit #{customer.unit}", reference: reference, phone: phone,
        gross: amount, fee: fee, net: net, packs_added: packs,
        created_at: paid_at || Time.current
      )
      customer.update!(packs_paid: customer.packs_paid + packs, credit: total - packs * PACK_PRICE)
      tx
    end
  end

  # Holds the money straight away (status pending). You pay it out and mark it completed.
  def self.request_withdrawal(amount:, phone:, ip: nil)
    ActsAsTenant.current_tenant.with_lock do
      available = balance
      amount = amount.present? ? parse_amount(amount) : available

      raise InvalidAmount, "Minimum withdrawal is KSh #{MIN_WITHDRAWAL.to_i}" if amount < MIN_WITHDRAWAL
      raise InvalidAmount, "You only have KSh #{available.to_i} available" if amount > available

      create!(kind: "withdrawal", status: "pending", source: "manual", label: "Withdrawal to #{phone}",
              phone: phone, net: amount, request_ip: ip)
    end
  end

  def as_row
    local = created_at.in_time_zone(ZONE)
    {
      id: id, type: kind, status: status, source: source, label: label, reference: reference,
      customer: customer_name, building: building_name, unit: unit, accountCode: account_code, phone: phone,
      packs: packs_added, gross: gross.to_f, fee: fee.to_f, net: net.to_f,
      date: local.strftime("%d %b %Y"), clock: local.strftime("%H:%M")
    }
  end
end