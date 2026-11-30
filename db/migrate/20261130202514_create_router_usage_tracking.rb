class CreateRouterUsageTracking < ActiveRecord::Migration[7.2]
  def change
    create_table :router_daily_usages do |t|
      t.bigint :account_id, null: false
      t.string :router_name, null: false
      t.date   :day, null: false
      t.bigint :bytes, null: false, default: 0
      t.timestamps
    end
    add_index :router_daily_usages, [:account_id, :router_name, :day],
              unique: true, name: 'idx_router_daily_usage_unique'

    # last counter we saw per voucher, so we can compute deltas
    create_table :router_user_counters do |t|
      t.bigint :account_id, null: false
      t.string :router_name, null: false
      t.string :username, null: false
      t.bigint :last_bytes, null: false, default: 0
    end
    add_index :router_user_counters, [:account_id, :router_name, :username],
              unique: true, name: 'idx_router_user_counters_unique'
  end
end
