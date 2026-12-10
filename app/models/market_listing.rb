class MarketListing < ApplicationRecord
  belongs_to :market_buyer
  has_many :market_events,   dependent: :delete_all
  has_many :market_payments, dependent: :destroy

  # The ONE place prices live. The buyer page and landing page read these from /api/market/pricing,
  # so what buyers see is always what they are charged.
  PRICING = {
    daily_rate: 50,        # KSh per day
    monthly_price: 500,    # KSh for monthly_days
    monthly_days: 30,
    max_daily_days: 30,
    trial_hours: 12
  }.freeze

  BILLINGS  = %w[daily monthly].freeze
  MATERIALS = %w[plastic paper metal glass organic equipment transport other].freeze
  STATUSES  = %w[awaiting_payment pending_review approved rejected paused expired].freeze

  validates :title, :material, :contact_phone, presence: true
  validates :material, inclusion: { in: MATERIALS }
  validates :billing, inclusion: { in: BILLINGS }
  validates :days, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: PRICING[:max_daily_days] }
  validates :status, inclusion: { in: STATUSES }
  validates :price, numericality: { greater_than: 0 }, allow_nil: true

  before_validation :set_days_and_amount
  before_validation :set_initial_status, on: :create

  def self.amount_for(billing, days)
    billing == 'monthly' ? PRICING[:monthly_price] : days.to_i * PRICING[:daily_rate]
  end

  def self.duration_for(billing, days)
    billing == 'monthly' ? PRICING[:monthly_days].days : days.to_i.days
  end

  # What collectors can see: approved, inside its time window, buyer still verified
  scope :live, -> {
    joins(:market_buyer)
      .where(status: 'approved', market_buyers: { status: 'verified' })
      .where('starts_at <= :now AND ends_at > :now', now: Time.current)
  }

  scope :for_area, ->(area) {
    next all if area.blank?
    a = area.to_s.downcase.strip
    where("areas IS NULL OR areas = '' OR LOWER(areas) LIKE ?", "%#{sanitize_sql_like(a)}%")
  }

  def sponsored? = plan == 'featured'
  def live? = status == 'approved' && starts_at.present? && ends_at.present? && Time.current.between?(starts_at, ends_at)
  def on_free_trial? = paid_at.nil? && trial_requested && approved_at.present?

  # 'approved' in the database but past its end time shows as 'ended'
  def effective_status
    status == 'approved' && ends_at.present? && ends_at <= Time.current ? 'ended' : status
  end

  # Admin approves. Free trial hours start NOW (at approval), not when the buyer created the listing.
  def approve!
    raise ArgumentError, 'Buyer is not verified yet. Verify them first.' unless market_buyer.verified?
    now = Time.current

    # edited while still running: just put it back live, don't hand out more time
    if approved_at.present? && ends_at.present? && ends_at > now
      return update!(status: 'approved', rejection_reason: nil)
    end

    if paid_at.present?
      update!(status: 'approved', approved_at: approved_at || now, starts_at: now,
              ends_at: now + self.class.duration_for(billing, days), rejection_reason: nil)
    elsif trial_requested && approved_at.nil?
      raise ArgumentError, 'This buyer already used their free 12 hours' if market_buyer.free_trial_used?
      transaction do
        market_buyer.update!(free_trial_used_at: now)
        update!(status: 'approved', approved_at: now, starts_at: now,
                ends_at: now + PRICING[:trial_hours].hours, rejection_reason: nil)
      end
    else
      raise ArgumentError, 'Listing is not paid and has no free trial to start'
    end
  end

  def reject!(reason) = update!(status: 'rejected', rejection_reason: reason)

  # A completed payment lands here (from the M-Pesa callback, the status check, or "mark paid" by an admin).
  # Already reviewed before (e.g. after the free 12 hours)?  Goes live again straight away.
  # Time left on the free trial or on a paid period is kept and the new time is added after it.
  def apply_payment!(payment)
    with_lock do
      now = Time.current
      duration = self.class.duration_for(payment.billing, payment.days)
      attrs = { billing: payment.billing, days: payment.days, amount_due: payment.amount,
                paid_at: now, payment_reference: payment.mpesa_receipt }
      if approved_at.present? && %w[approved paused pending_review].include?(status)
        base = [ends_at || now, now].max
        attrs.merge!(starts_at: starts_at || now, ends_at: base + duration)
      elsif status == 'awaiting_payment'
        attrs[:status] = 'pending_review'
      end
      update!(attrs)
    end
  end

  # System admin got the money outside the STK flow (cash, another M-Pesa number)
  def mark_paid!(reference)
    payment = market_payments.create!(market_buyer: market_buyer, amount: amount_due, billing: billing, days: days,
                                      status: 'completed', source: 'manual', mpesa_receipt: reference, paid_at: Time.current)
    apply_payment!(payment)
  end

  def extend_30_days!
    now = Time.current
    base = [ends_at || now, now].max
    update!(status: 'approved', approved_at: approved_at || now, starts_at: starts_at || now,
            ends_at: base + PRICING[:monthly_days].days)
  end

  def public_json
    { id: id, title: title, material: material, description: description, price: price&.to_f,
      unit: unit, areas: areas, company: market_buyer.company_name, logo_url: logo_url,
      contact_phone: contact_phone, whatsapp_phone: whatsapp_phone.presence || contact_phone,
      sponsored: sponsored?, ends_at: ends_at, verified: true }
  end

  private

  def set_days_and_amount
    self.days = PRICING[:monthly_days] if billing == 'monthly'
    self.amount_due = self.class.amount_for(billing, days)
  end

  def set_initial_status
    self.status = trial_requested ? 'pending_review' : 'awaiting_payment'
  end
end