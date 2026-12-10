class MarketPaymentsAndFreeTrial < ActiveRecord::Migration[7.2]
   def change
    add_column :market_buyers, :free_trial_used_at, :datetime

    # listings now run on exact times (needed for the 12 free hours), not whole dates
    remove_index  :market_listings, column: [:status, :starts_on, :ends_on]
    remove_column :market_listings, :starts_on, :date
    remove_column :market_listings, :ends_on, :date
    add_column :market_listings, :starts_at, :datetime
    add_column :market_listings, :ends_at, :datetime
    add_column :market_listings, :approved_at, :datetime
    add_column :market_listings, :billing, :string, null: false, default: 'daily'   # daily | monthly
    add_column :market_listings, :days, :integer, null: false, default: 7
    add_column :market_listings, :trial_requested, :boolean, null: false, default: false
    add_index  :market_listings, [:status, :starts_at, :ends_at]

    create_table :market_payments do |t|
      t.references :market_listing, null: false, foreign_key: true
      t.references :market_buyer,   null: false, foreign_key: true
      t.decimal :amount, precision: 10, scale: 2, null: false
      t.string  :billing, null: false            # what was bought: daily | monthly
      t.integer :days, null: false
      t.string  :phone
      t.string  :status, null: false, default: 'pending'   # pending completed failed cancelled
      t.string  :source, null: false, default: 'mpesa'     # mpesa | manual
      t.string  :checkout_request_id
      t.string  :merchant_request_id
      t.string  :mpesa_receipt
      t.string  :result_desc
      t.datetime :paid_at
      t.timestamps
    end
    add_index :market_payments, :checkout_request_id, unique: true
  end
end



