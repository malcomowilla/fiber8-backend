class HotspotAppBroadcastJob < ApplicationJob
  # include Sidekiq::Job
  queue_as :default
  # A retry would send the same push to every phone again.
  # sidekiq_options retry: false

  # Runs outside tenant scope, so account_id is explicit.
  def perform(notification_id, account_id)
    ActsAsTenant.without_tenant do
      # Atomic claim: whoever flips sent_at first sends; any second run stops here.
      claimed = HotspotAppNotification.where(id: notification_id, sent_at: nil)
                                      .update_all(sent_at: Time.current)
      return if claimed.zero?

      note = HotspotAppNotification.find(notification_id)
      stats = HotspotPushService.broadcast(
        account_id: account_id, title: note.title, body: note.body,
        data: { type: 'broadcast', id: note.id }
      )
      note.update_columns(device_count: stats[:devices], sent_count: stats[:delivered])
    end
  end
end