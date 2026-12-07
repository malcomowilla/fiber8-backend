class AddFlatFeeBagsAndSchedules < ActiveRecord::Migration[7.2]
 def change
    # optional per-customer override, null = company default (200)
    add_column :collector_customers, :monthly_fee, :decimal, precision: 10, scale: 2

    create_table :collector_bag_movements do |t|
      t.references :account, null: false, foreign_key: true
      t.references :collector_customer, foreign_key: true
      t.references :collector_building, foreign_key: true
      t.string  :kind, null: false      # stock_in | issued | returned | adjustment
      t.integer :quantity, null: false  # always positive, except adjustment (signed)
      t.string  :note
      t.timestamps
    end

    create_table :collector_schedules do |t|
      t.references :account, null: false, foreign_key: true
      t.references :collector_building, null: false, foreign_key: true
      t.integer :weekday, null: false   # 0 = Sunday ... 6 = Saturday
      t.string  :start_time
      t.string  :note
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :collector_schedules, %i[collector_building_id weekday], unique: true

    create_table :collector_pickups do |t|
      t.references :account, null: false, foreign_key: true
      t.references :collector_building, null: false, foreign_key: true
      t.date   :date, null: false
      t.string :status, null: false, default: "pending" # pending | done | missed
      t.string :note
      t.timestamps
    end
    add_index :collector_pickups, %i[collector_building_id date], unique: true
  end
end
