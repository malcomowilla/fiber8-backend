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