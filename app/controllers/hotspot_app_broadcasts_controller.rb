class HotspotAppBroadcastsController < ApplicationController
  set_current_tenant_through_filter
  before_action :set_tenant
  before_action :require_signed_in_admin

  def set_tenant
    @account = Account.find_by(subdomain: request.headers['X-Subdomain'])
    return render json: { error: 'Invalid tenant' }, status: :not_found unless @account
    ActsAsTenant.current_tenant = @account
  end

  # GET /api/hotspot_app_broadcasts
  def index
    render json: {
      reachable: HotspotAppSession.where.not(fcm_token: nil).distinct.count(:fcm_token),
      app_users: HotspotAppSession.distinct.count(:phone),
      broadcasts: HotspotAppNotification.order(created_at: :desc).limit(50).map { |n| serialize(n) }
    }
  end

  # POST /api/hotspot_app_broadcasts { title, body }
  def create
    note = HotspotAppNotification.new(
      title: params[:title].to_s.strip, body: params[:body].to_s.strip,
      kind: 'broadcast', sent_by: current_user.username.presence || current_user.email
    )

    if note.save
      HotspotAppBroadcastJob.perform_async(note.id, ActsAsTenant.current_tenant.id)
      ActivtyLog.create(action: 'create', ip: request.remote_ip,
        description: "Sent app broadcast: #{note.title}",
        user_agent: request.user_agent, user: current_user.username || current_user.email,
        date: Time.current)
      render json: serialize(note), status: :created
    else
      render json: { error: note.errors.full_messages.to_sentence }, status: :unprocessable_entity
    end
  end

  private

  # Tighten this with your CanCanCan ability if only some roles may broadcast.
  def require_signed_in_admin
    render json: { error: 'Unauthorized' }, status: :unauthorized unless current_user
  end

  def serialize(n)
    { id: n.id, title: n.title, body: n.body, sent_by: n.sent_by,
      sent_count: n.sent_count, created_at: n.created_at.iso8601 }
  end
end