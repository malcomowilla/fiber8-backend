# ---------- app/controllers/market_controller.rb  (collectors, inside the dashboard) ----------
class MarketController < ApplicationController
  # NOTE: uses the same login your other collector endpoints use. Replace require_collector_login with your own check.
  before_action :require_collector_login

  # GET /api/market?material=plastic&area=Nairobi
  def index
    scope = MarketListing.live.includes(:market_buyer).for_area(params[:area])
    scope = scope.where(material: params[:material]) if params[:material].present?
    listings = scope.to_a.sort_by { |l| [l.sponsored? ? 0 : 1, -l.created_at.to_i] }
    render json: listings.map(&:public_json)
  end

  # POST /api/market/:id/track   { kind: "view" | "call" | "whatsapp" | "report" }
  # One event per collector company, per listing, per kind, per day, so counts can't be inflated by repeat taps.
  def track
    listing = MarketListing.live.find(params[:id])
    kind = params[:kind].to_s
    return head :unprocessable_entity unless MarketEvent::KINDS.include?(kind)

    account_id = ActsAsTenant.current_tenant&.id
    event = MarketEvent.find_or_create_by(market_listing: listing, account_id: account_id, kind: kind, day: Date.current)
    if event.previously_new_record?
      column = { 'view' => :views_count, 'call' => :contacts_count, 'whatsapp' => :contacts_count, 'report' => :reports_count }[kind]
      MarketListing.update_counters(listing.id, column => 1)
    end
    head :no_content
  end

  private

  def require_collector_login
    # e.g. head :unauthorized unless current_user&.collector_admin?
    head :unauthorized unless defined?(current_user) && current_user
  end
end

# ---------- app/controllers/market_admin_controller.rb  (system admin) ----------
class MarketAdminController < ApplicationController
  skip_before_action :enforce_ip_allowlist, raise: false
  before_action :require_system_admin

  # GET /api/market_admin/overview
  def overview
    render json: {
      buyers_pending: MarketBuyer.where(status: 'pending').count,
      listings_to_review: MarketListing.where(status: 'pending_review').count,
      live: MarketListing.live.count,
      revenue_this_month: MarketListing.where(paid_at: Time.current.all_month).where.not(payment_reference: 'FREE-TRIAL').sum(:amount_due).to_f
    }
  end

  # GET /api/market_admin/buyers
  def buyers
    render json: MarketBuyer.order(created_at: :desc).map { |b|
      b.as_json(only: %i[id company_name contact_name email phone_number buyer_type status verification_notes verified_at created_at])
       .merge(listings_count: b.market_listings.count)
    }
  end

  # PATCH /api/market_admin/buyers/:id  { status: "verified"|"suspended"|"pending", verification_notes }
  def update_buyer
    buyer = MarketBuyer.find(params[:id])
    return render(json: { error: 'Invalid status' }, status: :unprocessable_entity) unless %w[pending verified suspended].include?(params[:status])
    buyer.update!(status: params[:status], verification_notes: params[:verification_notes].presence || buyer.verification_notes,
                  verified_at: (params[:status] == 'verified' ? Time.current : buyer.verified_at))
    render json: buyer
  end

  # GET /api/market_admin/listings?status=pending_review
  def listings
    scope = MarketListing.includes(:market_buyer).order(created_at: :desc)
    scope = scope.where(status: params[:status]) if params[:status].present?
    render json: scope.limit(300).map { |l| admin_json(l) }
  end

  def approve
    listing = MarketListing.find(params[:id])
    listing.approve!
    render json: admin_json(listing)
  rescue ArgumentError => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def reject
    listing = MarketListing.find(params[:id])
    listing.reject!(params[:reason].presence || 'Not accepted')
    render json: admin_json(listing)
  end

  # Cash / manual M-Pesa received outside the STK flow
  def mark_paid
    listing = MarketListing.find(params[:id])
    listing.mark_paid!(params[:reference].presence || "MANUAL-#{Time.current.to_i}")
    render json: admin_json(listing)
  end

  # First month free
  def grant_free
    listing = MarketListing.find(params[:id])
    listing.grant_free!
    render json: admin_json(listing)
  end

  def extend
    listing = MarketListing.find(params[:id])
    listing.extend_30_days!
    render json: admin_json(listing)
  end

  def pause
    listing = MarketListing.find(params[:id])
    listing.update!(status: 'paused')
    render json: admin_json(listing)
  end

  private

  def require_system_admin
    return if current_system_admin
    render json: { error: 'Not authorized' }, status: :unauthorized unless performed?
  end

  def admin_json(l)
    l.as_json(only: %i[id title material description price unit areas contact_phone plan status amount_due paid_at
                       payment_reference starts_on ends_on rejection_reason views_count contacts_count reports_count created_at])
     .merge(company: l.market_buyer.company_name, buyer_status: l.market_buyer.status, buyer_id: l.market_buyer_id)
  end
end

