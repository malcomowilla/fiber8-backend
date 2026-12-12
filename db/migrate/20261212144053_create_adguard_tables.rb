class CreateAdguardTables < ActiveRecord::Migration[7.2]
 def change
    create_table :adguard_settings do |t|
      t.references :account, null: false, foreign_key: true
      t.references :nas_router, foreign_key: true
      t.string  :disk,         default: 'usb1'
      t.string  :container_ip, default: '172.18.8.2'
      t.string  :gateway_ip,   default: '172.18.8.1'
      t.integer :web_port,     default: 8082
      t.integer :setup_port,   default: 8083
      t.string  :username
      t.string  :password
      t.string  :platform_ip
      t.string  :hotspot_cidr
      t.boolean :installed, default: false
      t.timestamps
    end

    create_table :adguard_clients do |t|
      t.references :account, null: false, foreign_key: true
      t.string  :name,       null: false
      t.string  :identifier, null: false
      t.string  :kind, default: 'manual'
      t.bigint  :subscriber_id
      t.boolean :safe_search,   default: true
      t.boolean :safe_browsing, default: true
      t.boolean :parental,      default: false
      t.boolean :enforced,      default: true
      t.jsonb   :blocked_services, default: []
      t.string  :sync_error
      t.timestamps
    end
    add_index :adguard_clients, [:account_id, :name], unique: true

    add_column :hotspot_packages, :securenet, :boolean, default: false, null: false
  end
end
