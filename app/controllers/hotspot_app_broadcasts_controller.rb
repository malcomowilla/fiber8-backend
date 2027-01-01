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
    title = params[:title].to_s.strip
    body  = params[:body].to_s.strip

    # Double-click / resend guard
    if HotspotAppNotification.where(title: title, body: body).where('created_at > ?', 2.minutes.ago).exists?
      return render json: { error: 'You just sent this exact message. Wait a couple of minutes before sending it again.' },
                    status: :unprocessable_entity
    end

    note = HotspotAppNotification.new(
      title: title, body: body, kind: 'broadcast',
      sent_by: current_user.username.presence || current_user.email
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

  # DELETE /api/hotspot_app_broadcasts/:id
  # Removes it from customers' Messages. A push already delivered can't be recalled.
  def destroy
    note = HotspotAppNotification.find_by(id: params[:id])
    return render json: { error: 'Not found' }, status: :not_found unless note

    note.destroy!
    ActivtyLog.create(action: 'delete', ip: request.remote_ip,
      description: "Deleted app broadcast: #{note.title}",
      user_agent: request.user_agent, user: current_user.username || current_user.email,
      date: Time.current)
    head :no_content
  end

  # POST /api/hotspot_app_broadcasts/test { phone }
  # Sends a push to one phone only, so you can check that push works.
  def send_test
    digits = params[:phone].to_s.gsub(/\D/, '')
    return render json: { error: 'Enter a valid phone number' }, status: :unprocessable_entity if digits.length < 9

    stats = HotspotPushService.notify_phone(
      account_id: ActsAsTenant.current_tenant.id,
      phone: "0#{digits[-9..]}",
      title: 'Test notification',
      body: 'If you can read this, push notifications work on this phone.',
      data: { type: 'test' }
    )
    render json: stats
  end

  private

  # Tighten this with your CanCanCan ability if only some roles may broadcast.
  def require_signed_in_admin
    render json: { error: 'Unauthorized' }, status: :unauthorized unless current_user
  end

  def serialize(n)
    { id: n.id, title: n.title, body: n.body, sent_by: n.sent_by,
      sent_count: n.sent_count, device_count: n.device_count,
      sent_at: n.sent_at&.iso8601, created_at: n.created_at.iso8601 }
  end
end