class MarketPaymentCallbacksController < ApplicationController
  skip_before_action :verify_authenticity_token, raise: false
  skip_before_action :enforce_ip_allowlist, raise: false
  skip_before_action :set_current_tenant, raise: false

  def create
    token = ENV['MARKET_CALLBACK_TOKEN']
    if token.present? && !ActiveSupport::SecurityUtils.secure_compare(params[:t].to_s, token)
      return head :forbidden
    end

    MarketPayments.handle_callback(JSON.parse(request.raw_post))
    render json: { ResultCode: 0, ResultDesc: 'Accepted' }
  rescue StandardError => e
    Rails.logger.error "Market payment callback error: #{e.class} #{e.message}"
    render json: { ResultCode: 0, ResultDesc: 'Accepted' }
  end
end

