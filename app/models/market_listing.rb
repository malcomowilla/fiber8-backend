class MarketListing < ApplicationRecord
  belongs_to :market_buyer
  has_many :market_events, dependent: :delete_all

  PLANS = { 'standard' => 2000, 'featured' => 5000 }.freeze   # KSh per 30 days, change anytime
  DURATION_DAYS = 30
  MATERIALS = %w[plastic paper metal glass organic equipment transport other].freeze
  STATUSES = %w[awaiting_payment pending_review approved rejected paused expired].freeze

  validates :title, :material, :contact_phone, presence: true
  validates :material, inclusion: { in: MATERIALS }
  validates :plan, inclusion: { in: PLANS.keys }
  validates :status, inclusion: { in: STATUSES }
  validates :price, numericality: { greater_than: 0 }, allow_nil: true

  before_validation :set_amount_due, on: :create

  # What collectors can see: approved, inside its dates, buyer still verified
  scope :live, -> {
    joins(:market_buyer)
      .where(status: 'approved', market_buyers: { status: 'verified' })
      .where('starts_on <= ? AND ends_on >= ?', Date.current, Date.current)
  }

  scope :for_area, ->(area) {
    next all if area.blank?
    a = area.to_s.downcase.strip
    where("areas IS NULL OR areas = '' OR LOWER(areas) LIKE ?", "%#{sanitize_sql_like(a)}%")
  }

  def sponsored? = plan == 'featured'
  def live? = status == 'approved' && starts_on && ends_on && Date.current.between?(starts_on, ends_on)

  # Called by the M-Pesa callback OR by the system admin ("mark paid")
  def mark_paid!(reference)
    return if paid_at.present?
    update!(paid_at: Time.current, payment_reference: reference,
            status: status == 'awaiting_payment' ? 'pending_review' : status)
  end

  # Free trial month: skips payment, still needs approval
  def grant_free!
    update!(amount_due: 0, paid_at: Time.current, payment_reference: 'FREE-TRIAL',
            status: 'pending_review')
  end

  def approve!
    raise ArgumentError, 'Buyer is not verified' unless market_buyer.verified?
    raise ArgumentError, 'Listing is not paid' unless paid_at.present?
    update!(status: 'approved', starts_on: Date.current, ends_on: Date.current + DURATION_DAYS,
            rejection_reason: nil)
  end

  def reject!(reason) = update!(status: 'rejected', rejection_reason: reason)

  # Renewal: buyer pays again, admin extends from the later of today / current end
  def extend_30_days!
    base = [ends_on || Date.current, Date.current].max
    update!(status: 'approved', starts_on: starts_on || Date.current, ends_on: base + DURATION_DAYS)
  end

  def public_json
    { id: id, title: title, material: material, description: description, price: price&.to_f,
      unit: unit, areas: areas, company: market_buyer.company_name, logo_url: logo_url,
      contact_phone: contact_phone, whatsapp_phone: whatsapp_phone.presence || contact_phone,
      sponsored: sponsored?, ends_on: ends_on, verified: true }
  end

  private

  def set_amount_due
    self.amount_due = PLANS[plan] if amount_due.to_d.zero?
  end
end