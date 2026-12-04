class AddLoyaltyRewardFieldsToHotspotPackages < ActiveRecord::Migration[7.2]
  def change
    add_column :hotspot_packages, :loyalty_redeemable, :boolean, default: false, null: false
    add_column :hotspot_packages, :loyalty_points_cost, :integer # nil = use price
  end
end
