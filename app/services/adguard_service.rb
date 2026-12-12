require 'net/http'
require 'json'

class AdguardService
  class Error < StandardError; end

  LIST      = 'securenet'.freeze
  CONTAINER = 'AdGuardHome'.freeze
  SAFE_ENGINES = { bing: true, duckduckgo: true, ecosia: true, google: true, pixabay: true, yandex: true, youtube: true }.freeze

  def initialize(setting)
    @s = setting
    @router = setting.nas_router
    raise Error, 'Choose a router first' unless @router
  end

  # ───────────── AdGuard HTTP API (through router dst-nat) ─────────────
  def api(method, path, body = nil, port: @s.web_port, auth: true, timeout: 6)
    uri = URI("http://#{@router.ip_address}:#{port}#{path}")
    req = { get: Net::HTTP::Get, post: Net::HTTP::Post }.fetch(method).new(uri)
    req.basic_auth(@s.username, @s.password) if auth
    if body
      req['Content-Type'] = 'application/json'
      req.body = body.to_json
    end
    res = Net::HTTP.start(uri.host, uri.port, open_timeout: 3, read_timeout: timeout) { |h| h.request(req) }
    raise Error, "AdGuard replied #{res.code}: #{res.body.to_s[0, 200]}" unless res.is_a?(Net::HTTPSuccess)
    return {} if res.body.blank?
    JSON.parse(res.body)
  rescue JSON::ParserError
    {}
  rescue SocketError, SystemCallError, Net::OpenTimeout, Net::ReadTimeout => e
    raise Error, "Cannot reach AdGuard on #{@router.ip_address}:#{port} (#{e.class}). Run Diagnose."
  end

  def configure!(username, password)
    api(:post, '/control/install/configure',
        { web: { ip: '0.0.0.0', port: 80 }, dns: { ip: '0.0.0.0', port: 53 }, username: username, password: password },
        port: @s.setup_port, auth: false)
  end

  def stats  = api(:get, '/control/stats')
  def status = api(:get, '/control/status', timeout: 4)

  # ───────────── RouterOS API helpers ─────────────
  def with_router
    c = RouterosApiClient.new(@router.ip_address, @router.username.to_s, @router.password.to_s, timeout: 8)
    c.connect
    yield c
  rescue RouterosApiClient::ApiError, SystemCallError, SocketError, IO::TimeoutError => e
    raise Error, "Router connection failed: #{e.message}"
  ensure
    c&.close
  end

  def rows(reply)
    reply.select { |s| s.first == '!re' }.map do |s|
      s.each_with_object({}) do |w, h|
        next unless w.start_with?('=')
        k, v = w[1..].split('=', 2)
        h[k] = v
      end
    end
  end

  def trap?(reply) = reply.last.first == '!trap'

  def run(c, words)
    r = c.talk(words)
    if trap?(r)
      msg = r.last.find { |w| w.start_with?('=message=') }&.sub('=message=', '') || 'Unknown MikroTik error'
      raise Error, "RouterOS: #{msg}"
    end
    r
  end

  # ───────────── Router + container snapshot ─────────────
  def router_snapshot
    with_router do |c|
      mode   = rows(c.talk(['/system/device-mode/print'])).first || {}
      res    = rows(c.talk(['/system/resource/print'])).first || {}
      creply = c.talk(['/container/print'])
      pkg    = !trap?(creply)
      cont   = pkg ? rows(creply).find { |r| r['name'] == CONTAINER || r['hostname'] == CONTAINER } : nil
      disks  = rows(c.talk(['/disk/print']))
      total  = res['total-memory'].to_i
      free   = res['free-memory'].to_i
      {
        container_mode: %w[true yes].include?(mode['container'].to_s),
        container_package: pkg,
        container: cont && { id: cont['.id'], status: cont['status'], interface: cont['interface'] },
        cpu_load: res['cpu-load'].to_i,
        ram_used_pct: total.positive? ? ((total - free) * 100.0 / total).round : 0,
        ram_total_mb: total / 1_048_576,
        uptime: res['uptime'], version: res['version'], board: res['board-name'],
        disks: disks.map { |d| { name: d['slot'] || d['name'], size_mb: d['size'].to_i / 1_048_576, free_mb: d['free'].to_i / 1_048_576 } }
      }
    end
  end

  def health
    snap = router_snapshot
    t = Time.now
    ag =
      begin
        st = status
        { reachable: true, ms: ((Time.now - t) * 1000).round, version: st['version'],
          running: st['running'], protection_enabled: st['protection_enabled'] }
      rescue Error => e
        { reachable: false, error: e.message }
      end
    snap.merge(adguard: ag)
  end

  def container_action(op)
    id = router_snapshot.dig(:container, :id)
    raise Error, 'Container not found on the router. Run the install script first.' unless id
    with_router do |c|
      case op
      when 'start' then run(c, ['/container/start', "=numbers=#{id}"])
      when 'stop'  then run(c, ['/container/stop', "=numbers=#{id}"])
      when 'restart'
        run(c, ['/container/stop', "=numbers=#{id}"])
        12.times do
          sleep 1.5
          st = rows(c.talk(['/container/print', "?.id=#{id}"])).first
          break if st && st['status'] == 'stopped'
        end
        run(c, ['/container/start', "=numbers=#{id}"])
      else raise Error, 'Unknown action'
      end
    end
    true
  end

  # ───────────── Detailed diagnosis with fix instructions ─────────────
  def diagnose
    items = []
    snap =
      begin
        router_snapshot
      rescue Error => e
        return [{ key: 'router', ok: false, title: 'Cannot connect to the router API',
                  fix: "#{e.message}\n1. Check the router is online in Routers.\n2. Check the WireGuard/VPN tunnel is up.\n3. Check the API service: /ip/service print (api, port 8728 must be enabled) and the router username/password." }]
      end

    items << { key: 'package', ok: snap[:container_package], title: 'Container package installed',
               fix: "Download 'Extra packages' for your exact RouterOS version and CPU architecture from mikrotik.com/download, extract container-x.x.npk, upload it to Files, then run /system/reboot.\nCheck: /system/package/print should list 'container'." }
    items << { key: 'mode', ok: snap[:container_mode], title: 'Container mode enabled (device-mode)',
               fix: "Run: /system/device-mode/update container=yes\nThen within 5 minutes press the router's RESET button briefly (or unplug power for 5 s and plug back in). A software reboot does not work. Do NOT hold reset 5+ s, that factory-resets the router.\nCheck: /system/device-mode/print shows container: yes." }
    items << { key: 'disk', ok: snap[:disks].any?, title: 'USB disk detected',
               fix: "Plug in the USB drive, then run /disk/print. If it shows no filesystem, format it:\n/disk/format-drive usb1 file-system=ext4 label=usb1\n(this erases the drive). The disk name must match the 'Disk' field in Setup." }
    cont = snap[:container]
    items << { key: 'exists', ok: cont.present?, title: 'AdGuard container created',
               fix: "Run the install script (Step 2). If it fails on '/container/add', check:\n- /container/add ? to see the supported parameter names (mounts= vs mountlists=)\n- the router has internet and DNS: /ip/dns/set servers=1.1.1.1 allow-remote-requests=yes\n- the root-dir path exists on the USB disk." }
    if cont
      ok = cont[:status] == 'running'
      items << { key: 'running', ok: ok, title: "Container is #{cont[:status]}",
                 fix: "Run: /log/print where topics~\"container\"\nCommon causes:\n- 'extracting' for a long time: the image is still downloading. Wait, then check again.\n- 'error' / pull failed: the router cannot reach registry-1.docker.io. Check /ip/dns and the WAN NAT.\n- disk full: /disk/print and free some space.\n- wrong architecture: the image must match your CPU (arm64 / arm / x86).\nThen use 'Restart container' in the Health tab." }
    end

    ag_ok, ag_msg = begin; status; [true, nil]; rescue Error => e; [false, e.message]; end
    items << { key: 'adguard', ok: ag_ok, title: 'AdGuard API reachable from the platform',
               fix: "#{ag_msg}\n1. Click 'Apply router rules' (creates the NAT + firewall rules for platform access).\n2. Check 'Platform WireGuard IP' is really the IP the router sees the platform as.\n3. If the setup wizard was not finished, use Step 5 'Finish setup'.\n4. Make sure no earlier drop rule in /ip/firewall/filter blocks forwarded traffic to #{@s.container_ip}." }
    items
  end

  # ───────────── Router rules (idempotent, safe to re-run) ─────────────
  def ensure_rule(c, path, comment, attrs, front: false)
    return if rows(c.talk(["#{path}/print", "?comment=#{comment}"])).any?
    words = ["#{path}/add"] + attrs.map { |k, v| "=#{k}=#{v}" } + ["=comment=#{comment}"]
    if front
      first = rows(c.talk(["#{path}/print", '?dynamic=false'])).first
      words << "=place-before=#{first['.id']}" if first
    end
    run(c, words)
  end

  def apply_rules!
    ip     = @s.container_ip
    subnet = ip.sub(/\.\d+\z/, '.0/24')
    plat   = @s.platform_ip
    raise Error, 'Set the platform WireGuard IP first' if plat.blank?
    nat = '/ip/firewall/nat'
    fw  = '/ip/firewall/filter'

    with_router do |c|
      ensure_rule c, nat, 'securenet-container-masq',
                  { chain: 'srcnat', 'src-address' => subnet, action: 'masquerade', 'out-interface-list' => 'WAN' }
      %w[udp tcp].each do |p|
        ensure_rule c, nat, "securenet-dns-#{p}",
                    { chain: 'dstnat', 'src-address-list' => LIST, protocol: p, 'dst-port' => '53',
                      action: 'dst-nat', 'to-addresses' => ip, 'to-ports' => '53' }, front: true
      end
      { @s.web_port => 80, @s.setup_port => 3000 }.each do |ext, int|
        ensure_rule c, nat, "securenet-mgmt-#{ext}",
                    { chain: 'dstnat', 'src-address' => plat, 'dst-address' => @router.ip_address, protocol: 'tcp',
                      'dst-port' => ext, action: 'dst-nat', 'to-addresses' => ip, 'to-ports' => int }, front: true
      end
      ensure_rule c, fw, 'securenet-mgmt-fw',
                  { chain: 'forward', 'src-address' => plat, 'dst-address' => ip, protocol: 'tcp', 'dst-port' => '80,3000', action: 'accept' }, front: true
      %w[udp tcp].each do |p|
        ensure_rule c, fw, "securenet-dns-#{p}-fw",
                    { chain: 'forward', 'src-address-list' => LIST, 'dst-address' => ip, protocol: p, 'dst-port' => '53', action: 'accept' }, front: true
      end
      ensure_rule c, fw, 'securenet-block-dot',
                  { chain: 'forward', 'src-address-list' => LIST, protocol: 'tcp', 'dst-port' => '853', action: 'drop' }, front: true
      ensure_rule c, fw, 'securenet-container-out',
                  { chain: 'forward', 'src-address' => ip, action: 'accept' }, front: true
    end
    ensure_hotspot_client! if @s.hotspot_cidr.present? && @s.username.present?
    true
  end

  # ───────────── Clients ─────────────
  def client_payload(c)
    {
      name: c.name, ids: [c.identifier],
      use_global_settings: false, use_global_blocked_services: false,
      filtering_enabled: true,
      parental_enabled: c.parental, safebrowsing_enabled: c.safe_browsing,
      safesearch_enabled: c.safe_search,
      safe_search: SAFE_ENGINES.merge(enabled: c.safe_search),
      blocked_services: Array(c.blocked_services), tags: [], upstreams: []
    }
  end

  def remote_client_names
    (api(:get, '/control/clients')['clients'] || []).map { |x| x['name'] }
  end

  def push_client!(c)
    if remote_client_names.include?(c.name)
      api(:post, '/control/clients/update', { name: c.name, data: client_payload(c) })
    else
      api(:post, '/control/clients/add', client_payload(c))
    end
    c.enforced ? enforce!(c) : unenforce!(c)
    c.update_columns(sync_error: nil)
  end

  def remove_client!(c)
    begin
      api(:post, '/control/clients/delete', { name: c.name })
    rescue Error => e
      Rails.logger.warn "adguard delete client: #{e.message}"
    end
    unenforce!(c)
  end

  def enforce!(c)
    tag = "securenet-c#{c.id}"
    with_router do |r|
      next if rows(r.talk(['/ip/firewall/address-list/print', "?comment=#{tag}"])).any?
      run(r, ['/ip/firewall/address-list/add', "=list=#{LIST}", "=address=#{c.identifier}", "=comment=#{tag}"])
    end
  end

  def unenforce!(c)
    tag = "securenet-c#{c.id}"
    with_router do |r|
      rows(r.talk(['/ip/firewall/address-list/print', "?comment=#{tag}"])).each do |row|
        r.talk(['/ip/firewall/address-list/remove', "=.id=#{row['.id']}"])
      end
    end
  end

  # One shared AdGuard client for every SecureNet hotspot user (they are matched by hotspot CIDR;
  # only SecureNet users are redirected to AdGuard, so only they ever hit it).
  def ensure_hotspot_client!
    c = AdguardClient.find_or_initialize_by(name: 'securenet-hotspot')
    c.assign_attributes(identifier: @s.hotspot_cidr, kind: 'hotspot', safe_search: true, safe_browsing: true,
                        parental: true, enforced: false)
    c.save!
    push_client!(c)
  end
end
