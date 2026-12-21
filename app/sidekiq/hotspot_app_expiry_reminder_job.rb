class HotspotAppExpiryReminderJob
  include Sidekiq::Job

  def perform
    ActsAsTenant.without_tenant do
      HotspotVoucher.where(expiration: Time.current..30.minutes.from_now)
                    .where.not(phone: [nil, '']).find_each do |v|
        key = "app_expiry_push:#{v.id}"
        next if Rails.cache.exist?(key)
        Rails.cache.write(key, true, expires_in: 2.days)

        HotspotPushService.notify_phone(
          account_id: v.account_id, phone: v.phone,
          title: 'Your internet is ending soon ⏳',
          body: "#{v.package} expires in about 30 minutes. Renew in the app.",
          data: { type: 'expiry' }
        )
      end
    end
  end
end

