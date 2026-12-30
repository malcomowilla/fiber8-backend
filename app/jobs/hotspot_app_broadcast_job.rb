class HotspotAppBroadcastJob < ApplicationJob
  # include Sidekiq::Job
  queue_as :default

  # Runs outside tenant scope, so account_id is explicit.
  def perform(notification_id, account_id)
    ActsAsTenant.without_tenant do
      note = HotspotAppNotification.find_by(id: notification_id)
      return unless note

      count = HotspotAppSession.where(account_id: account_id).where.not(fcm_token: nil)
                               .distinct.count(:fcm_token)

      HotspotPushService.broadcast(
        account_id: account_id, title: note.title, body: note.body,
        data: { type: 'broadcast', id: note.id }
      )
      note.update_columns(sent_count: count)
    end
  end
end