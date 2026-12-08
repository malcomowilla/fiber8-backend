class CreateCollectorManualEntries < ActiveRecord::Migration[7.2]
  def change
    create_table :collector_manual_entries do |t|
      t.references :account, null: false, foreign_key: true
      t.string  :kind, null: false            # expense | drawing | capital
      t.string  :category                     # only for expenses: fuel, wages, bags, disposal, repairs, other
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.date    :entry_date, null: false
      t.string  :description
      t.timestamps
    end
    add_index :collector_manual_entries, %i[account_id entry_date]
  end
end
