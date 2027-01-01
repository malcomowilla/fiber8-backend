class AddDeliveryFieldsToHotspotAppNotifications < ActiveRecord::Migration[7.2]
  def change
    add_column :hotspot_app_notifications, :sent_at, :datetime
    add_column :hotspot_app_notifications, :device_count, :integer, null: false, default: 0
  end
end
