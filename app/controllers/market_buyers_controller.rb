
class MarketBuyerBaseController < ApplicationController
  # Buyers are NOT tenants/accounts, so skip whatever your app uses to force a tenant or IP allowlist.
  # Adjust these names to match your ApplicationController (raise: false = no error if the callback doesn't exist).
  skip_before_action :enforce_ip_allowlist, raise: false
  skip_before_action :set_current_tenant, raise: false
 
  private
 
  # The JWT is already signed, so the cookie only needs to be encrypted (cookies.encrypted is the standard Rails form).
  # secure is only forced on real https, so login also survives a refresh on http://localhost in development.
  # SameSite Lax (not Strict) so the cookie is also sent when the buyer arrives from your landing page link.
  def issue_buyer_cookie(buyer)
    token = JWT.encode({ market_buyer_id: buyer.id, exp: 24.hours.from_now.to_i }, ENV['JWT_SECRET_KEY'], 'HS256')
    cookies.encrypted[:jwt_market_buyer] = {
      value: token, httponly: true, secure: request.ssl?, same_site: :lax,
      expires: 24.hours.from_now, path: '/'
    }
  end
 
  def current_market_buyer
    return @current_market_buyer if defined?(@current_market_buyer)
    token = cookies.encrypted[:jwt_market_buyer]
    @current_market_buyer =
      if token.blank?
        Rails.logger.info 'market buyer: no jwt_market_buyer cookie on this request'
        nil
      else
        begin
          payload = JWT.decode(token, ENV['JWT_SECRET_KEY'], true, algorithm: 'HS256').first
          MarketBuyer.find_by(id: payload['market_buyer_id'])
        rescue StandardError => e
          Rails.logger.warn "market buyer: bad token (#{e.class}: #{e.message})"
          nil
        end
      end
  end
 
  def require_market_buyer
    return if current_market_buyer && current_market_buyer.status != 'suspended'
    render json: { error: 'Please log in' }, status: :unauthorized
  end
 
  def buyer_json(b)
    { id: b.id, company_name: b.company_name, contact_name: b.contact_name, email: b.email,
      phone_number: b.phone_number, buyer_type: b.buyer_type, status: b.status,
      free_trial_used: b.free_trial_used? }
  end
end
 
# ---------- app/controllers/market_buyers_controller.rb ----------
class MarketBuyersController < MarketBuyerBaseController
  before_action :require_market_buyer, only: :me
 
  # GET /api/market/pricing  (public: landing page and buyer portal both read this)
  def pricing
    render json: MarketListing::PRICING
  end
 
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
    cookies.delete(:jwt_market_buyer, path: '/')
    head :no_content
  end
 
  def me
    render json: buyer_json(current_market_buyer)
  end
end