class CreateMarket < ActiveRecord::Migration[7.2]
 def change
    create_table :market_buyers do |t|
      t.string :company_name, null: false
      t.string :contact_name
      t.string :email, null: false
      t.string :phone_number, null: false
      t.string :password_digest, null: false
      t.string :buyer_type, null: false, default: 'recycler' # recycler organic equipment transport ngo other
      t.string :status, null: false, default: 'pending'       # pending verified suspended
      t.text   :verification_notes
      t.datetime :verified_at
      t.timestamps
    end
    add_index :market_buyers, :email, unique: true

    create_table :market_listings do |t|
      t.references :market_buyer, null: false, foreign_key: true
      t.string  :title, null: false
      t.string  :material, null: false            # plastic paper metal glass organic equipment transport other
      t.text    :description
      t.decimal :price, precision: 10, scale: 2   # per unit, optional
      t.string  :unit, null: false, default: 'kg'
      t.string  :areas                            # "nairobi, kiambu" (blank = everywhere)
      t.string  :contact_phone, null: false
      t.string  :whatsapp_phone
      t.string  :logo_url
      t.string  :plan, null: false, default: 'standard'   # standard | featured
      t.string  :status, null: false, default: 'awaiting_payment'
      # awaiting_payment -> pending_review -> approved -> expired / paused / rejected
      t.decimal :amount_due, precision: 10, scale: 2, null: false, default: 0
      t.datetime :paid_at
      t.string  :payment_reference
      t.date    :starts_on
      t.date    :ends_on
      t.string  :rejection_reason
      t.integer :views_count, null: false, default: 0
      t.integer :contacts_count, null: false, default: 0
      t.integer :reports_count, null: false, default: 0
      t.timestamps
    end
    add_index :market_listings, [:status, :starts_on, :ends_on]

    create_table :market_events do |t|
      t.references :market_listing, null: false, foreign_key: true
      t.bigint  :account_id            # the collector company that viewed/clicked (never shown to buyers)
      t.string  :kind, null: false     # view call whatsapp report
      t.date    :day, null: false
      t.timestamps
    end
    add_index :market_events, [:market_listing_id, :account_id, :kind, :day], name: 'idx_market_events_dedupe'
  end
end
