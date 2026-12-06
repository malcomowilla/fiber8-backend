# A monthly invoice for one customer. Payment status is not stored: it is worked out from the
# customer's payments (cash and M-Pesa), which cover the oldest invoices first.
class CollectorInvoice < ApplicationRecord
  acts_as_tenant(:account, require_tenant: true)

  belongs_to :collector_customer, optional: true
  belongs_to :collector_building, optional: true

  validates :number, :period, :issued_on, :due_on, :total, presence: true
  validates :packs, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 100 }

  def self.today
    Time.find_zone(CollectorTransaction::ZONE).today
  end

  # Returns [invoice, created]. One invoice per customer per month: asking again returns the existing one.
  def self.generate_for(customer, period:, packs: 1)
    period = period.beginning_of_month
    invoice = nil
    created = false

    ActsAsTenant.current_tenant.with_lock do
      invoice = find_by(collector_customer_id: customer.id, period: period)
      unless invoice
        price = CollectorTransaction::PACK_PRICE
        invoice = create!(
          number: next_number(period), period: period, issued_on: today, due_on: today + 7.days,
          packs: packs, unit_price: price, total: price * packs,
          collector_customer_id: customer.id, collector_building_id: customer.collector_building_id,
          customer_name: customer.name, customer_phone: customer.phone,
          building_name: customer.collector_building&.name, unit: customer.unit,
          account_code: customer.account_code
        )
        created = true
      end
    end
    [invoice, created]
  end

  # TKI-202612-0001 ("TKI" so it can never be mistaken for an ISP "INV" payment reference)
  def self.next_number(period)
    prefix = "TKI-#{period.strftime('%Y%m')}-"
    last = where("number LIKE ?", "#{prefix}%").maximum(:number)
    format("%s%04d", prefix, last ? last.split("-").last.to_i + 1 : 1)
  end

  # Rows for the frontend, with paid / balance / status filled in.
  def self.rows(scope)
    invoices = scope.order(period: :desc, number: :desc).to_a
    paid = paid_amounts(invoices)
    invoices.map { |i| i.as_row(paid[i.id] || BigDecimal("0")) }
  end

  # A customer's payments (from the month of their first invoice onwards) pay off their oldest invoices first.
  def self.paid_amounts(invoices)
    customer_ids = invoices.map(&:collector_customer_id).compact.uniq
    return {} if customer_ids.empty?

    zone = Time.find_zone(CollectorTransaction::ZONE)
    by_customer = where(collector_customer_id: customer_ids).order(:period, :id).to_a.group_by(&:collector_customer_id)
    payments = CollectorTransaction.where(kind: "payment", status: "completed", collector_customer_id: customer_ids)
                                   .pluck(:collector_customer_id, :created_at, :gross)
    paid = {}
    by_customer.each do |customer_id, list|
      first = list.first.period
      from = zone.local(first.year, first.month, 1)
      pool = payments.select { |cid, at, _| cid == customer_id && at >= from }.sum { |_, _, gross| gross }
      list.each do |invoice|
        take = [pool, invoice.total].min
        paid[invoice.id] = take
        pool -= take
      end
    end
    paid
  end

  def as_row(paid)
    state = paid >= total ? "paid" : (paid.positive? ? "partial" : "unpaid")
    {
      id: id, number: number, period: period.strftime("%Y-%m"), periodLabel: period.strftime("%B %Y"),
      issuedOn: issued_on.strftime("%d %b %Y"), dueOn: due_on.strftime("%d %b %Y"),
      packs: packs, unitPrice: unit_price.to_f, total: total.to_f, paid: paid.to_f,
      balance: (total - paid).to_f, status: state,
      customerId: collector_customer_id, customer: customer_name, customerPhone: customer_phone,
      building: building_name, unit: unit, accountCode: account_code
    }
  end
end

