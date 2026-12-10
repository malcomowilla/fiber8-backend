class MarketAdminController < ApplicationController
  skip_before_action :enforce_ip_allowlist, raise: false
  before_action :require_system_admin

  # GET /api/market_admin/overview
  def overview
    render json: {
      buyers_pending: MarketBuyer.where(status: 'pending').count,
      listings_to_review: MarketListing.where(status: 'pending_review').count,
      live: MarketListing.live.count,
      revenue_this_month: MarketPayment.where(status: 'completed', paid_at: Time.current.all_month).sum(:amount).to_f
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

  # Toggle "Sponsored" (shown first with a label). Sold by hand for now, so there is no buyer-facing price for it.
  def feature
    listing = MarketListing.find(params[:id])
    listing.update!(plan: listing.plan == 'featured' ? 'standard' : 'featured')
    render json: admin_json(listing)
  end

  private

  def require_system_admin
    return if current_system_admin
    render json: { error: 'Not authorized' }, status: :unauthorized unless performed?
  end

  def admin_json(l)
    l.as_json(only: %i[id title material description price unit areas contact_phone plan billing days amount_due paid_at
                       payment_reference trial_requested approved_at starts_at ends_at rejection_reason
                       views_count contacts_count reports_count created_at])
     .merge(status: l.effective_status, company: l.market_buyer.company_name, buyer_status: l.market_buyer.status,
            buyer_id: l.market_buyer_id, on_free_trial: l.on_free_trial?)
  end
end