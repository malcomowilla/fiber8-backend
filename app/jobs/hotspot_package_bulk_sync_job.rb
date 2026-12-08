class HotspotPackageBulkSyncJob < ApplicationJob
  queue_as :default

  def perform(account_id, package_ids)
    tenant = Account.find_by(id: account_id)
    return unless tenant

    ActsAsTenant.with_tenant(tenant) do
      HotspotPackage.where(id: package_ids, account_id: tenant.id).find_each do |pkg|
        HotspotPackageSyncer.call(pkg)
      end
    end

    Rails.logger.info "HotspotPackageBulkSyncJob: finished #{package_ids.size} package(s) for tenant #{account_id}"
  rescue => e
    Rails.logger.error "HotspotPackageBulkSyncJob failed for tenant #{account_id}: #{e.message}"
  end
end