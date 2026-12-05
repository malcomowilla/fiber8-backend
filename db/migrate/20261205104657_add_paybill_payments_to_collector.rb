class AddPaybillPaymentsToCollector < ActiveRecord::Migration[7.2]
  def up
    # customer: the account number they type when paying via paybill
    add_column :collector_customers, :account_code, :string
    add_column :collector_customers, :credit, :decimal, precision: 12, scale: 2, default: 0, null: false
    add_index  :collector_customers, :account_code, unique: true

    # transactions: M-Pesa receipt (unique, blocks duplicate callbacks), status, where the money came from
    add_column :collector_transactions, :reference, :string
    add_column :collector_transactions, :status, :string, default: "completed", null: false
    add_column :collector_transactions, :source, :string, default: "manual", null: false
    add_column :collector_transactions, :phone, :string
    add_column :collector_transactions, :packs_added, :integer, default: 0, null: false
    add_index  :collector_transactions, :reference, unique: true

    # payments that arrive with a wrong/unknown account number wait here for you to allocate
    create_table :collector_unmatched_payments do |t|
      t.string   :reference, null: false
      t.string   :bill_ref
      t.decimal  :amount, precision: 12, scale: 2, null: false
      t.string   :phone
      t.string   :payer_name
      t.datetime :paid_at
      t.string   :status, default: "unallocated", null: false
      t.timestamps
    end
    add_index :collector_unmatched_payments, :reference, unique: true

    # give existing customers a code
    execute "UPDATE collector_customers SET account_code = 'TK' || (1000 + id) WHERE account_code IS NULL"
  end

  def down
    drop_table :collector_unmatched_payments
    remove_index  :collector_transactions, :reference
    remove_column :collector_transactions, :packs_added
    remove_column :collector_transactions, :phone
    remove_column :collector_transactions, :source
    remove_column :collector_transactions, :status
    remove_column :collector_transactions, :reference
    remove_index  :collector_customers, :account_code
    remove_column :collector_customers, :credit
    remove_column :collector_customers, :account_code
  end
end
