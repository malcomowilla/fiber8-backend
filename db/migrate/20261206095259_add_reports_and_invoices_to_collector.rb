class AddReportsAndInvoicesToCollector < ActiveRecord::Migration[7.2]
 def up
    # Every payment remembers who paid and for which building at the time,
    # so reports stay correct even if a customer later moves or a building is deleted.
    add_column :collector_transactions, :collector_building_id, :bigint
    add_column :collector_transactions, :customer_name, :string
    add_column :collector_transactions, :building_name, :string
    add_column :collector_transactions, :unit, :string
    add_column :collector_transactions, :account_code, :string
    add_column :collector_transactions, :request_ip, :string # where a withdrawal was requested from
    add_index  :collector_transactions, :collector_building_id
    add_index  :collector_transactions, %i[account_id created_at]
    add_foreign_key :collector_transactions, :collector_buildings, on_delete: :nullify

    # fill in the snapshots for payments that already exist
    execute <<~SQL
      UPDATE collector_transactions t
      SET collector_building_id = c.collector_building_id, customer_name = c.name,
          unit = c.unit, account_code = c.account_code
      FROM collector_customers c
      WHERE t.collector_customer_id = c.id
    SQL
    execute <<~SQL
      UPDATE collector_transactions t SET building_name = b.name
      FROM collector_buildings b WHERE t.collector_building_id = b.id
    SQL

    create_table :collector_invoices do |t|
      t.references :account, null: false, foreign_key: true
      t.references :collector_customer, foreign_key: { on_delete: :nullify }
      t.references :collector_building, foreign_key: { on_delete: :nullify }
      t.string  :number, null: false
      t.date    :period, null: false # first day of the billed month
      t.date    :issued_on, null: false
      t.date    :due_on, null: false
      t.integer :packs, null: false, default: 1
      t.decimal :unit_price, precision: 12, scale: 2, null: false
      t.decimal :total, precision: 12, scale: 2, null: false
      t.string  :customer_name
      t.string  :customer_phone
      t.string  :building_name
      t.string  :unit
      t.string  :account_code
      t.timestamps
    end
    add_index :collector_invoices, %i[account_id number], unique: true
    add_index :collector_invoices, %i[collector_customer_id period], unique: true
  end

  def down
    drop_table :collector_invoices
    remove_foreign_key :collector_transactions, :collector_buildings
    remove_index  :collector_transactions, %i[account_id created_at]
    remove_index  :collector_transactions, :collector_building_id
    %i[request_ip account_code unit building_name customer_name collector_building_id].each do |col|
      remove_column :collector_transactions, col
    end
  end
end




