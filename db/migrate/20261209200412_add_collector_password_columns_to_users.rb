class AddCollectorPasswordColumnsToUsers < ActiveRecord::Migration[7.2]
 def change
    add_column :users, :password_changed_at, :datetime
    add_column :users, :reset_code_digest, :string
    add_column :users, :reset_code_sent_at, :datetime
    add_column :users, :reset_attempts, :integer, default: 0, null: false
  end
end
