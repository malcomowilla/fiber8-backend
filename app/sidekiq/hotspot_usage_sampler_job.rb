# app/jobs/hotspot_usage_sampler_job.rb
class HotspotUsageSamplerJob
  include Sidekiq::Job
  
  queue_as :default





def perform
  # Only accounts that have at least one hotspot package with a router attached
  account_ids = ActsAsTenant.without_tenant do
    HotspotPackage.where.not(nas_router: [nil, '']).distinct.pluck(:account_id)
  end

  Account.where(id: account_ids).find_each do |account|
    ActsAsTenant.with_tenant(account) do
      tz = GeneralSetting.first&.timezone || Rails.application.config.time_zone
      Time.use_zone(tz) do
        day = Time.zone.today

        # Routers attached to this account's hotspot packages (PPPoE-only routers are skipped)
        router_names = HotspotPackage.where.not(nas_router: [nil, '']).distinct.pluck(:nas_router)
        NasRouter.where(name: router_names).each { |nas| sample_router(account, nas, day) }
      end
    end
  end
end



 
  private

  def sample_router(account, nas, day)
    users = fetch_users(nas)
    return if users.nil?

    scope     = RouterUserCounter.where(account_id: account.id, router_name: nas.name)
    baselined = scope.exists?          # first run for a router only records a baseline
    existing  = scope.index_by(&:username)

    total_delta = 0
    upserts = []

    users.each do |name, bytes|
      rec = existing[name]
      if rec
        next if bytes == rec.last_bytes
        # counter went DOWN => voucher was recreated/reset, so count from zero
        delta = bytes >= rec.last_bytes ? bytes - rec.last_bytes : bytes
      else
        delta = baselined ? bytes : 0
      end
      total_delta += delta
      upserts << { account_id: account.id, router_name: nas.name, username: name, last_bytes: bytes }
    end

    RouterUserCounter.upsert_all(upserts, unique_by: :idx_router_user_counters_unique) if upserts.any?

    if total_delta.positive?
      row = RouterDailyUsage.find_or_create_by!(account_id: account.id, router_name: nas.name, day: day)
      RouterDailyUsage.update_counters(row.id, bytes: total_delta)
    end
  rescue => e
    Rails.logger.error "UsageSampler #{nas.name}: #{e.class} #{e.message}"
  end

  # => { "voucher" => lifetime_bytes } or nil if the router is unreachable
  

    def fetch_users(nas)
    client = RouterosApiClient.new(nas.ip_address, nas.username.to_s, nas.password.to_s, timeout: 8)
    client.connect
    users  = client.talk(['/ip/hotspot/user/print',   '=.proplist=name,bytes-in,bytes-out'])
                   .select { |s| s.first == '!re' }.map { |s| to_h(s) }
    active = client.talk(['/ip/hotspot/active/print', '=.proplist=user,bytes-in,bytes-out'])
                   .select { |s| s.first == '!re' }.map { |s| to_h(s) }

    live = Hash.new(0)
    active.each { |a| live[a['user']] += a['bytes-in'].to_i + a['bytes-out'].to_i }

    users.each_with_object({}) do |u, h|
      h[u['name']] = u['bytes-in'].to_i + u['bytes-out'].to_i + live[u['name']]
    end
  rescue => e
    Rails.logger.error "UsageSampler fetch_users #{nas.name}: #{e.class} #{e.message}"
    nil
  ensure
    client&.close
  end

  def to_h(sentence)
    sentence.each_with_object({}) do |w, h|
      next unless w.start_with?('=')
      k, v = w[1..].split('=', 2)
      h[k] = v
    end
  end
end