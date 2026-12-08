class AddMikrotikProfileNameToHotspotPackages < ActiveRecord::Migration[7.2]
  def change
    add_column :hotspot_packages, :mikrotik_profile_name, :string
  end
end
