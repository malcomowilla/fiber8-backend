class BackfillMikrotikProfileNameToHotspotPackages < ActiveRecord::Migration[7.2]
 class AddMikrotikProfileNameToHotspotPackages < ActiveRecord::Migration[7.0]
  def up
    add_column :hotspot_packages, :mikrotik_profile_name, :string
    execute <<~SQL
      UPDATE hotspot_packages
      SET mikrotik_profile_name = name
      WHERE sync_status = 'synced'
    SQL
  end

  def down
    remove_column :hotspot_packages, :mikrotik_profile_name
  end
end
end
