class MarketController < ApplicationController
  before_action :require_collector_login   # delete this line + method below if your base class already does it

  # GET /api/collector/market?material=plastic&area=Nairobi
  def index
    scope = MarketListing.live.includes(:market_buyer).for_area(params[:area])
    scope = scope.where(material: params[:material]) if params[:material].present?
    listings = scope.to_a.sort_by { |l| [l.sponsored? ? 0 : 1, -l.created_at.to_i] }
    render json: listings.map(&:public_json)
  end

  # POST /api/collector/market/:id/track   { kind: "view" | "call" | "whatsapp" | "report" }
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
    head :unauthorized unless defined?(current_user) && current_user
  end
end