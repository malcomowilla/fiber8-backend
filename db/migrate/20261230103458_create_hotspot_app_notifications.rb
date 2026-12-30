class CreateHotspotAppNotifications < ActiveRecord::Migration[7.2]
  def change
    create_table :hotspot_app_notifications do |t|
      t.references :account, null: false, foreign_key: true
      t.string  :title, null: false
      t.text    :body, null: false
      t.string  :kind, null: false, default: 'broadcast'
      t.string  :sent_by
      t.integer :sent_count, null: false, default: 0
      t.timestamps
    end
    add_index :hotspot_app_notifications, [:account_id, :created_at]
  end
end
