# ---------- app/controllers/market_buyer_base_controller.rb ----------
class MarketBuyerBaseController < ApplicationController
  # Buyers are NOT tenants/accounts, so skip whatever your app uses to force a tenant or IP allowlist.
  # Adjust these names to match your ApplicationController (raise: false = no error if the callback doesn't exist).
  skip_before_action :enforce_ip_allowlist, raise: false
  skip_before_action :set_current_tenant, raise: false

  private

  def issue_buyer_cookie(buyer)
    token = JWT.encode({ market_buyer_id: buyer.id, exp: 24.hours.from_now.to_i }, ENV['JWT_SECRET_KEY'], 'HS256')
    cookies.encrypted.signed[:jwt_market_buyer] = { value: token, httponly: true, secure: true, same_site: :strict,
                                                    expires: 24.hours.from_now }
  end

  def current_market_buyer
    return @current_market_buyer if defined?(@current_market_buyer)
    token = cookies.encrypted.signed[:jwt_market_buyer]
    @current_market_buyer = begin
      payload = JWT.decode(token, ENV['JWT_SECRET_KEY'], true, algorithm: 'HS256').first
      MarketBuyer.find_by(id: payload['market_buyer_id'])
    rescue StandardError
      nil
    end
  end

  def require_market_buyer
    return if current_market_buyer&.status != 'suspended' && current_market_buyer
    render json: { error: 'Please log in' }, status: :unauthorized
  end

  def buyer_json(b)
    { id: b.id, company_name: b.company_name, contact_name: b.contact_name, email: b.email,
      phone_number: b.phone_number, buyer_type: b.buyer_type, status: b.status }
  end
end

# ---------- app/controllers/market_buyers_controller.rb ----------
class MarketBuyersController < MarketBuyerBaseController
  before_action :require_market_buyer, only: :me

  # POST /api/market/buyers/signup
  def signup
    buyer = MarketBuyer.new(params.permit(:company_name, :contact_name, :email, :phone_number,
                                           :buyer_type, :password, :password_confirmation))
    if buyer.save
      issue_buyer_cookie(buyer)
      render json: buyer_json(buyer), status: :created
    else
      render json: { errors: buyer.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # POST /api/market/buyers/login
  def login
    buyer = MarketBuyer.find_by(email: params[:email].to_s.strip.downcase)
    if buyer&.authenticate(params[:password]) && buyer.status != 'suspended'
      issue_buyer_cookie(buyer)
      render json: buyer_json(buyer)
    else
      render json: { error: 'Invalid email or password' }, status: :unauthorized
    end
  end

  def logout
    cookies.delete(:jwt_market_buyer)
    head :no_content
  end

  def me
    render json: buyer_json(current_market_buyer)
  end
end

# ---------- app/controllers/market_buyer_listings_controller.rb ----------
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

# ---------- app/services/market_payments.rb ----------
# Replace the body of request_stk with your existing STK push code (the one the ISP / SMS-credit purchases use).
# Put listing.id inside the account reference so the callback can find it, e.g. "MKT#{listing.id}".
# In your M-Pesa callback, when ResultCode == 0:
#     listing = MarketListing.find_by(id: ref.delete_prefix('MKT'))
#     listing&.mark_paid!(mpesa_receipt_number)
class MarketPayments
  def self.request_stk(listing:, phone:)
    # TODO: call your STK push here, amount: listing.amount_due, reference: "MKT#{listing.id}"
    { message: "Payment request sent to #{phone}. Enter your M-Pesa PIN.", amount: listing.amount_due.to_f }
  end
end

