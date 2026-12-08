class AddB2cFieldsToCollectorTransactions < ActiveRecord::Migration[7.2]
  def change
    add_column :collector_transactions, :conversation_id, :string
    add_column :collector_transactions, :failure_reason, :string
    add_column :collector_transactions, :completed_at, :datetime
    add_index :collector_transactions, :conversation_id, unique: true, where: "conversation_id IS NOT NULL"

    # the same M-Pesa receipt can never credit a wallet twice (replayed callbacks)
    add_index :collector_transactions, :reference, unique: true,
              where: "kind = 'payment' AND source = 'mpesa_paybill' AND reference IS NOT NULL",
              name: "index_collector_tx_unique_paybill_reference"
  end
end
