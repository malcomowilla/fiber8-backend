class HotspotPackageSyncer
  SECURENET_LIST = 'securenet'.freeze

  def self.call(pkg, old_name = nil)
    new(pkg, old_name).call
  end

  def initialize(pkg, old_name = nil)
    @pkg = pkg
    @old_name = old_name
  end

  def call
    nas = NasRouter.find_by(name: @pkg.nas_router, account_id: @pkg.account_id)
    return @pkg.update(sync_status: 'failed', sync_error: 'No router assigned') unless nas

    rate_limit = "#{@pkg.upload_limit}M/#{@pkg.download_limit}M"
    idle = @pkg.idle_timeout_seconds.present? ? "#{@pkg.idle_timeout_seconds}s" : 'none'

    client = RouterosApiClient.new(nas.ip_address, nas.username.to_s, nas.password.to_s, timeout: 10)
    client.connect

    existing_id = find_profile_id(client)

    attrs = [
      "=name=#{@pkg.name}",
      "=rate-limit=#{rate_limit}",
      "=session-timeout=#{validity_in_seconds}",
      "=idle-timeout=#{idle}",
      "=shared-users=#{@pkg.shared_users}"
    ]

    # SecureNet: put the user's IP in the "securenet" address-list on login so the
    # router redirects their DNS to AdGuard. On a set, an empty value clears it;
    # on an add, we simply leave it out when SecureNet is off.
    if @pkg.securenet
      attrs << "=address-list=#{SECURENET_LIST}"
    elsif existing_id
      attrs << '=address-list='
    end

    reply =
      if existing_id
        client.talk(['/ip/hotspot/user/profile/set', "=.id=#{existing_id}"] + attrs)
      else
        client.talk(['/ip/hotspot/user/profile/add'] + attrs)
      end

    if reply.last.first == '!trap'
      msg = reply.last.find { |w| w.start_with?('=message=') }&.sub('=message=', '') || 'Unknown MikroTik error'
      @pkg.update(sync_status: 'failed', sync_error: msg)
    else
      @pkg.update(sync_status: 'synced', synced_at: Time.current, sync_error: nil,
                  mikrotik_profile_name: @pkg.name)
    end
  rescue RouterosApiClient::ApiError => e
    @pkg.update(sync_status: 'failed', sync_error: e.message)
  rescue Errno::ETIMEDOUT, IO::TimeoutError
    @pkg.update(sync_status: 'failed', sync_error: "Router #{nas&.ip_address} timed out")
  rescue Errno::ECONNREFUSED, Errno::EHOSTUNREACH, SocketError => e
    @pkg.update(sync_status: 'failed', sync_error: "Router unreachable: #{e.message}")
  rescue => e
    @pkg.update(sync_status: 'failed', sync_error: e.message)
  ensure
    client&.close
  end

  private

  def find_profile_id(client)
    [@old_name, @pkg.mikrotik_profile_name, @pkg.name].compact_blank.uniq.each do |n|
      reply = client.talk(['/ip/hotspot/user/profile/print', "?name=#{n}"])
      sentence = reply.find { |s| s.first == '!re' }
      id = sentence&.find { |w| w.start_with?('=.id=') }&.sub('=.id=', '')
      return id if id
    end
    nil
  end

  def validity_in_seconds
    value = @pkg.validity.to_i
    return 0 if value <= 0

    case @pkg.validity_period_units.to_s.downcase
    when 'minute', 'minutes' then value * 60
    when 'hour', 'hours'     then value * 3600
    when 'day', 'days'       then value * 86400
    when 'week', 'weeks'     then value * 604800
    when 'month', 'months'   then value * 2_592_000
    else value * 86400
    end
  end
end