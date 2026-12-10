class MarketBuyerListingsController < MarketBuyerBaseController
  before_action :require_market_buyer
  before_action :set_listing, only: %i[update pause resume pay]

  # GET /api/market/my_listings
  def index
    render json: current_market_buyer.market_listings.order(created_at: :desc).map { |l| listing_json(l) }
  end

  # POST /api/market/my_listings
  def create
    listing = current_market_buyer.market_listings.new(listing_params)
    if listing.save
      render json: listing_json(listing), status: :created
    else
      render json: { errors: listing.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH /api/market/my_listings/:id  (editing a live listing sends it back to review so nobody swaps in a scam after approval)
  def update
    return render(json: { error: 'Rejected listings cannot be edited, create a new one' }, status: :unprocessable_entity) if @listing.status == 'rejected'
    attrs = listing_params.except(:plan)
    @listing.assign_attributes(attrs)
    @listing.status = 'pending_review' if @listing.status == 'approved' && @listing.changed?
    if @listing.save
      render json: listing_json(@listing)
    else
      render json: { errors: @listing.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def pause
    @listing.update!(status: 'paused') if @listing.status == 'approved'
    render json: listing_json(@listing)
  end

  def resume
    @listing.update!(status: 'approved') if @listing.status == 'paused' && @listing.live?
    render json: listing_json(@listing)
  end

  # POST /api/market/my_listings/:id/pay  { phone_number }
  # Starts the M-Pesa STK push. Wire MarketPayments.request_stk to your existing STK code.
  def pay
    return render(json: { error: 'Already paid' }, status: :unprocessable_entity) if @listing.paid_at.present? && @listing.status != 'approved'
    result = MarketPayments.request_stk(listing: @listing, phone: params[:phone_number])
    render json: result
  end

  private

  def set_listing
    @listing = current_market_buyer.market_listings.find(params[:id])
  end

  def listing_params
    params.permit(:title, :material, :description, :price, :unit, :areas, :contact_phone,
                  :whatsapp_phone, :logo_url, :plan)
  end

  # Buyers see ONLY counts, never which collector viewed or called
  def listing_json(l)
    l.as_json(only: %i[id title material description price unit areas contact_phone whatsapp_phone logo_url plan
                       status amount_due paid_at starts_on ends_on rejection_reason views_count contacts_count])
  end
end