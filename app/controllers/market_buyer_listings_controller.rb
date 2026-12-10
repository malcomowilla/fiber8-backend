class MarketBuyerListingsController < MarketBuyerBaseController
  before_action :require_market_buyer
  before_action :set_listing, only: %i[update pause resume pay payment_status]

  # GET /api/market/my_listings
  def index
    render json: current_market_buyer.market_listings.order(created_at: :desc).map { |l| listing_json(l) }
  end

  # POST /api/market/my_listings   (trial_requested: true = start with the free 12 hours)
  def create
    listing = current_market_buyer.market_listings.new(listing_params)
    if listing.trial_requested && current_market_buyer.free_trial_used?
      return render json: { error: 'You have already used your free 12 hours. Choose "Pay first" instead.' },
                    status: :unprocessable_entity
    end
    if listing.save
      render json: listing_json(listing), status: :created
    else
      render json: { errors: listing.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH /api/market/my_listings/:id  (editing a live listing sends it back to review)
  def update
    return render(json: { error: 'Rejected listings cannot be edited, create a new one' }, status: :unprocessable_entity) if @listing.status == 'rejected'
    @listing.assign_attributes(listing_params.except(:trial_requested, :billing, :days))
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
    @listing.update!(status: 'approved') if @listing.status == 'paused'
    render json: listing_json(@listing)
  end

  # POST /api/market/my_listings/:id/pay  { phone_number, billing: "daily"|"monthly", days }
  # Sends the M-Pesa PIN prompt to the buyer's phone.
  def pay
    return render(json: { error: 'This listing was not approved, so it cannot be paid for.' }, status: :unprocessable_entity) if @listing.status == 'rejected'

    billing = MarketListing::BILLINGS.include?(params[:billing]) ? params[:billing] : 'daily'
    days = billing == 'monthly' ? MarketListing::PRICING[:monthly_days] : params[:days].to_i
    unless days.between?(1, MarketListing::PRICING[:max_daily_days])
      return render json: { error: "Choose between 1 and #{MarketListing::PRICING[:max_daily_days]} days" }, status: :unprocessable_entity
    end

    payment = MarketPayments.request_stk(listing: @listing, phone: params[:phone_number], billing: billing, days: days)
    render json: { message: 'Check your phone and enter your M-Pesa PIN.', amount: payment.amount.to_f }
  rescue MarketPayments::Error => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  # GET /api/market/my_listings/:id/payment_status   (the page checks this every few seconds after "Pay")
  def payment_status
    payment = @listing.market_payments.where(source: 'mpesa').order(created_at: :desc).first
    return render json: { status: 'none' } unless payment

    MarketPayments.refresh(payment) if payment.status == 'pending' && payment.created_at < 15.seconds.ago
    payment.reload
    render json: { status: payment.status, message: payment.result_desc }
  end

  private

  def set_listing
    @listing = current_market_buyer.market_listings.find(params[:id])
  end

  def listing_params
    params.permit(:title, :material, :description, :price, :unit, :areas, :contact_phone,
                  :whatsapp_phone, :logo_url, :trial_requested, :billing, :days)
  end

  # Buyers see ONLY counts, never which collector viewed or called
  def listing_json(l)
    l.as_json(only: %i[id title material description price unit areas contact_phone whatsapp_phone logo_url
                       billing days amount_due trial_requested paid_at approved_at starts_at ends_at
                       rejection_reason views_count contacts_count])
     .merge(status: l.effective_status, on_free_trial: l.on_free_trial?)
  end
end
