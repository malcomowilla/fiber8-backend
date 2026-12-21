class CreateHotspotAppSessions < ActiveRecord::Migration[7.2]
  def change
    create_table :hotspot_app_sessions do |t|
      t.references :account, null: false, foreign_key: true
      t.string :phone, null: false
      t.string :device_id, null: false
      t.string :token_digest, null: false
      t.string :fcm_token
      t.string :platform
      t.datetime :last_seen_at
      t.timestamps
    end
    add_index :hotspot_app_sessions, :token_digest, unique: true
    add_index :hotspot_app_sessions, [:account_id, :phone]
    add_index :hotspot_app_sessions, :fcm_token
  end
end
