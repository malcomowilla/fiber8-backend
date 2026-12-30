class HotspotAppInboxController < HotspotAppController
  # GET /api/app/notifications
  def index
    render json: HotspotAppNotification.order(created_at: :desc).limit(50).map { |n|
      { id: n.id, title: n.title, body: n.body, created_at: n.created_at.iso8601 }
    }
  end
end

