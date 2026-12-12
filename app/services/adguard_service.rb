require 'net/http'
require 'json'

class AdguardService
  class Error < StandardError; end

  LIST        = 'securenet'.freeze
  WIZARD_PORT = 3000
  PROBE_PORTS = [80, 3000, 8080, 3001, 8000, 8081].freeze
  SAFE_ENGINES = { bing: true, duckduckgo: true, ecosia: true, google: true, pixabay: true, yandex: true, youtube: true }.freeze

  def initialize(setting)
    @s = setting
    @router = setting.nas_router
    raise Error, 'Choose a router first' unless @router
  end

  def container_name = @s.container_name.presence || 'AdGuardHome'

  # ───────────── Where the platform sends AdGuard API calls ─────────────
  def endpoint(kind = :web)
    if @s.access_mode == 'direct'
      [@s.container_ip, kind == :setup ? WIZARD_PORT : @s.container_web_port]
    else
      [@router.ip_address, kind == :setup ? @s.setup_port : @s.web_port]
    end
  end

  def api(method, path, body = nil, kind: :web, auth: true, timeout: 6)
    host, port = endpoint(kind)
    raise Error, 'AdGuard IP is empty. Open Setup and click "Detect container on this router".' if host.blank?
    if auth && (@s.username.blank? || @s.password.blank?)
      raise Error, 'AdGuard login is not saved yet. Open Setup > Connect and enter the AdGuard username and password.'
    end

    uri = URI("http://#{host}:#{port}#{path}")
    req = { get: Net::HTTP::Get, post: Net::HTTP::Post }.fetch(method).new(uri)
    req.basic_auth(@s.username, @s.password) if auth
    if body
      req['Content-Type'] = 'application/json'
      req.body = body.to_json
    end
    res = Net::HTTP.start(uri.host, uri.port, open_timeout: 3, read_timeout: timeout) { |h| h.request(req) }
    raise Error, 'AdGuard rejected the username/password. Re-enter them in Setup > Connect.' if res.code == '401'
    raise Error, "AdGuard replied #{res.code}: #{res.body.to_s[0, 200]}" unless res.is_a?(Net::HTTPSuccess)
    return {} if res.body.blank?
    JSON.parse(res.body)
  rescue JSON::ParserError
    {}
  rescue Errno::ECONNREFUSED
    raise Error, refused_hint(host, port, kind)
  rescue SocketError, SystemCallError, Net::OpenTimeout, Net::ReadTimeout => e
    raise Error, "No reply from #{host}:#{port} (#{e.class}). #{path_hint}"
  end

  def refused_hint(host, port, kind)
    base = "#{host}:#{port} refused the connection. "
    if kind == :setup
      base + "Port #{WIZARD_PORT} only works on a brand-new AdGuard that has not been set up yet. If AdGuard is already configured, use Setup > Connect instead."
    elsif @s.access_mode == 'direct'
      base + "Nothing listens on that container port. Click Detect to find the real web port."
    else
      base + "The router answered but nothing is behind it. Either the router rule is missing (Setup > Apply router rules), or AdGuard is not listening on container port #{@s.container_web_port} (Setup > Detect finds the real port)."
    end
  end

  def path_hint
    @s.access_mode == 'direct' ? 'The platform cannot route to the container IP. Switch to "via router" in Setup.' : 'Check the router is online and click Apply router rules in Setup.'
  end

  def configure!(username, password)
    api(:post, '/control/install/configure',
        { web: { ip: '0.0.0.0', port: 80 }, dns: { ip: '0.0.0.0', port: 53 }, username: username, password: password },
        kind: :setup, auth: false)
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

  def trap_message(reply)
    reply.last.find { |w| w.start_with?('=message=') }&.sub('=message=', '') || 'Unknown MikroTik error'
  end

  def run(c, words)
    r = c.talk(words)
    raise Error, "RouterOS: #{trap_message(r)}" if trap?(r)
    r
  end

  # ───────────── Container discovery (works for containers you built by hand) ─────────────
  def find_container(list)
    list.find { |r| r['name'].to_s == container_name } ||
      list.find { |r| [r['name'], r['hostname'], r['remote-image'], r['file']].join(' ') =~ /adguard/i }
  end

  def describe(row, veth)
    addr = veth && veth['address'].to_s.split(',').first.to_s.split('/').first
    {
      id: row['.id'], name: row['name'], status: row['status'],
      image: row['remote-image'] || row['file'], hostname: row['hostname'],
      interface: row['interface'], root_dir: row['root-dir'],
      mounts: row['mounts'] || row['mountlists'], start_on_boot: row['start-on-boot'],
      ip: addr.presence, gateway: veth && veth['gateway'],
      # RouterOS versions that report per-container usage expose it as fields like these.
      extras: row.select { |k, _| k =~ /cpu|mem|ram/i }
    }
  end

  def router_snapshot
    with_router do |c|
      mode   = rows(c.talk(['/system/device-mode/print'])).first || {}
      res    = rows(c.talk(['/system/resource/print'])).first || {}
      creply = c.talk(['/container/print'])
      pkg    = !trap?(creply)
      list   = pkg ? rows(creply) : []
      vreply = c.talk(['/interface/veth/print'])
      veths  = trap?(vreply) ? [] : rows(vreply)
      row    = find_container(list)
      veth   = row && veths.find { |v| v['name'] == row['interface'] }
      disks  = rows(c.talk(['/disk/print']))
      total  = res['total-memory'].to_i
      free   = res['free-memory'].to_i
      {
        container_mode: %w[true yes].include?(mode['container'].to_s),
        container_package: pkg,
        container: row && describe(row, veth),
        containers: list.map { |r| r['name'] || r['hostname'] },
        cpu_load: res['cpu-load'].to_i,
        ram_used_pct: total.positive? ? ((total - free) * 100.0 / total).round : 0,
        ram_total_mb: total / 1_048_576,
        uptime: res['uptime'], version: res['version'], board: res['board-name'],
        disks: disks.map { |d| { name: d['slot'] || d['name'], size_mb: d['size'].to_i / 1_048_576, free_mb: d['free'].to_i / 1_048_576 } }
      }
    end
  end

  # Asks the ROUTER to open a URL, so we learn which ports the container really answers on.
  def fetch_from_router(c, url)
    r = c.talk(['/tool/fetch', "=url=#{url}", '=mode=http', '=output=none', '=duration=4s'])
    return [true, nil] unless trap?(r)
    msg = trap_message(r)
    refused = msg =~ /connect|timeout|timed out|refused|unreachable|resolve|no route|couldn't/i
    [!refused, msg] # an HTTP error such as 401 or 404 still proves the port is open
  end

  def probe_ports(c, ip)
    open = PROBE_PORTS.select { |p| fetch_from_router(c, "http://#{ip}:#{p}/control/status").first }
    wizard =
      if open.include?(WIZARD_PORT)
        r = c.talk(['/tool/fetch', "=url=http://#{ip}:#{WIZARD_PORT}/control/install/get_addresses", '=mode=http', '=output=none', '=duration=4s'])
        !trap?(r)
      else
        false
      end
    { open: open, setup_mode: wizard }
  end

  def detect!
    snap = router_snapshot
    cont = snap[:container]
    unless cont
      msg = if !snap[:container_package] then 'The container package is not installed on this router.'
            else "No AdGuard container found on #{@router.name}. Containers here: #{snap[:containers].presence&.join(', ') || 'none'}."
            end
      return { found: false, message: msg, containers: snap[:containers],
               container_package: snap[:container_package], container_mode: snap[:container_mode] }
    end

    probe = cont[:ip] ? with_router { |c| probe_ports(c, cont[:ip]) } : { open: [], setup_mode: false }
    web = probe[:setup_mode] ? 80 : (probe[:open].first || @s.container_web_port)
    @s.update!(container_name: cont[:name].presence || container_name,
               container_ip: cont[:ip].presence || @s.container_ip,
               gateway_ip: cont[:gateway].presence || @s.gateway_ip,
               container_web_port: web)
    { found: true, container: cont, open_ports: probe[:open], setup_mode: probe[:setup_mode] }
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
    raise Error, 'Container not found on the router. Click Detect in Setup first.' unless id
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

  # ───────────── Checks with detailed fixes ─────────────
  def diagnose
    items = []
    snap =
      begin
        router_snapshot
      rescue Error => e
        return [{ key: 'router', ok: false, title: 'Cannot connect to the router API',
                  fix: "#{e.message}\n1. Check the router is online in Routers.\n2. Check the router API service: /ip/service print (api, port 8728 enabled) and the saved router username/password." }]
      end

    items << { key: 'package', ok: snap[:container_package], title: 'Container package installed',
               fix: "Download 'Extra packages' for your exact RouterOS version and CPU architecture from mikrotik.com/download, extract container-x.x.npk, upload it to Files, then run /system/reboot.\nCheck: /system/package/print should list 'container'." }
    items << { key: 'mode', ok: snap[:container_mode], title: 'Container mode enabled (device-mode)',
               fix: "Run: /system/device-mode/update container=yes\nThen within 5 minutes press the router's RESET button briefly (or unplug power for 5 s and plug back in). A software reboot does not work. Do NOT hold reset 5+ s, that factory-resets the router.\nCheck: /system/device-mode/print shows container: yes." }
    cont = snap[:container]
    items << { key: 'exists', ok: cont.present?, title: 'AdGuard container found',
               fix: "Click 'Detect container on this router'. If nothing is found, the container name does not contain 'adguard'. Type its exact name in Setup > Container name.\nOr run the install script under 'Fresh install'." }
    if cont
      items << { key: 'running', ok: cont[:status] == 'running', title: "Container is #{cont[:status]}",
                 fix: "Run: /log/print where topics~\"container\"\nCommon causes:\n- 'extracting': the image is still downloading. Wait.\n- pull failed: the router cannot reach registry-1.docker.io. Check /ip/dns and WAN NAT.\n- disk full: /disk/print.\n- wrong architecture for the CPU.\nThen use Restart container in the Health tab." }
      items << { key: 'ip', ok: cont[:ip].present?, title: 'Container IP known',
                 fix: "The veth '#{cont[:interface]}' has no address. Run /interface/veth/print detail, or type the AdGuard IP in Setup." }
    end
    items << { key: 'creds', ok: @s.username.present? && @s.password.present?, title: 'AdGuard login saved',
               fix: "Open Setup > Connect and enter the AdGuard admin username and password (the ones you use on the AdGuard web page)." }
    ag_ok, ag_msg = begin; status; [true, nil]; rescue Error => e; [false, e.message]; end
    items << { key: 'adguard', ok: ag_ok, title: 'AdGuard API reachable from the platform',
               fix: "#{ag_msg}\n1. Setup > Detect (finds the real web port).\n2. Setup > Connect (applies the router rules and tests the login).\n3. Make sure no earlier drop rule in /ip/firewall/filter blocks traffic to #{@s.container_ip}." }
    items
  end

  # ───────────── Router rules (idempotent: creates or updates) ─────────────
  def ensure_rule(c, path, comment, attrs, front: false)
    pairs = attrs.map { |k, v| "=#{k}=#{v}" }
    existing = rows(c.talk(["#{path}/print", "?comment=#{comment}"])).first
    if existing
      run(c, ["#{path}/set", "=.id=#{existing['.id']}"] + pairs)
      return
    end
    words = ["#{path}/add"] + pairs + ["=comment=#{comment}"]
    if front
      first = rows(c.talk(["#{path}/print", '?dynamic=false'])).first
      words << "=place-before=#{first['.id']}" if first
    end
    run(c, words)
  end

  def ensure_masq(c, ip)
    generic = rows(c.talk(['/ip/firewall/nat/print', '?chain=srcnat', '?action=masquerade']))
              .any? { |r| r['src-address'].blank? && r['disabled'] != 'true' }
    return if generic # your existing masquerade already gives the container internet
    subnet = ip.sub(/\.\d+\z/, '.0/24')
    ensure_rule c, '/ip/firewall/nat', 'securenet-container-masq',
                { chain: 'srcnat', 'src-address' => subnet, action: 'masquerade', 'out-interface-list' => 'WAN' }
  end

  def apply_rules!
    ip = @s.container_ip
    raise Error, 'AdGuard IP is empty. Click "Detect container on this router" in Setup first.' if ip.blank?
    nat = '/ip/firewall/nat'
    fw  = '/ip/firewall/filter'
    web = @s.container_web_port

    with_router do |c|
      ensure_masq(c, ip)
      %w[udp tcp].each do |p|
        ensure_rule c, nat, "securenet-dns-#{p}",
                    { chain: 'dstnat', 'src-address-list' => LIST, protocol: p, 'dst-port' => '53',
                      action: 'dst-nat', 'to-addresses' => ip, 'to-ports' => '53' }, front: true
        ensure_rule c, fw, "securenet-dns-#{p}-fw",
                    { chain: 'forward', 'src-address-list' => LIST, 'dst-address' => ip, protocol: p, 'dst-port' => '53', action: 'accept' }, front: true
      end
      if @s.access_mode != 'direct'
        # Only matches traffic sent to the router's own (WireGuard) address, so it is not exposed elsewhere.
        { @s.web_port => web, @s.setup_port => WIZARD_PORT }.each do |ext, int|
          ensure_rule c, nat, "securenet-mgmt-#{ext}",
                      { chain: 'dstnat', 'dst-address' => @router.ip_address, protocol: 'tcp',
                        'dst-port' => ext, action: 'dst-nat', 'to-addresses' => ip, 'to-ports' => int }, front: true
        end
      end
      ensure_rule c, fw, 'securenet-mgmt-fw',
                  { chain: 'forward', 'dst-address' => ip, protocol: 'tcp', 'dst-port' => "#{web},#{WIZARD_PORT}", action: 'accept' }, front: true
      ensure_rule c, fw, 'securenet-block-dot',
                  { chain: 'forward', 'src-address-list' => LIST, protocol: 'tcp', 'dst-port' => '853', action: 'drop' }, front: true
      ensure_rule c, fw, 'securenet-container-out',
                  { chain: 'forward', 'src-address' => ip, action: 'accept' }, front: true
    end

    begin
      ensure_hotspot_client! if @s.hotspot_cidr.present? && @s.username.present?
    rescue Error => e
      Rails.logger.warn "securenet hotspot client: #{e.message}"
    end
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

  # One shared AdGuard client for every SecureNet hotspot user (matched by hotspot CIDR).
  def ensure_hotspot_client!
    c = AdguardClient.find_or_initialize_by(name: 'securenet-hotspot')
    c.assign_attributes(identifier: @s.hotspot_cidr, kind: 'hotspot', safe_search: true, safe_browsing: true,
                        parental: true, enforced: false)
    c.save!
    push_client!(c)
  end
end