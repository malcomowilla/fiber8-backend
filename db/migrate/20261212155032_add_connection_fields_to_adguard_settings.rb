class AddConnectionFieldsToAdguardSettings < ActiveRecord::Migration[7.2]
  def change
    add_column :adguard_settings, :container_name,     :string,  default: 'AdGuardHome'
    add_column :adguard_settings, :container_web_port, :integer, default: 80
    add_column :adguard_settings, :access_mode,        :string,  default: 'nat'
  end
end
