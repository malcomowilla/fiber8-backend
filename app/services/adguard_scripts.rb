class AdguardScripts
  def self.device_mode
    <<~ROS
      # Enable container mode (one time per router)
      /system/device-mode/update container=yes
      # RouterOS now says: "update: please activate by turning power off or pressing reset button or mode button in 5m00s"
      # Within 5 minutes you MUST press the reset button briefly (or unplug power for 5 seconds and plug it back in).
      # A software reboot (/system/reboot) does NOT activate it.
      # Do NOT hold the reset button for 5+ seconds, that factory-resets the router.
    ROS
  end

  # For people who already built the container by hand: run this and compare with what Detect found.
  def self.inspect_existing
    <<~ROS
      /container/print detail
      /interface/veth/print detail
      /ip/address/print where interface~"veth"
      /container/mounts/print detail
      /ip/firewall/nat/print where comment~"securenet"
      /ip/firewall/filter/print where comment~"securenet"
      /system/resource/print
    ROS
  end

  def self.install(s)
    disk = s.disk.presence || 'usb1'
    ip   = s.container_ip.presence || '172.18.8.2'
    gw   = s.gateway_ip.presence || '172.18.8.1'
    name = s.container_name.presence || 'AdGuardHome'
    <<~ROS
      # AdGuard Home installer for a FRESH setup. Needs container package + container mode.
      # Safe to re-run: every step checks if it already exists.

      :do { /file add name="#{disk}/adguard" type=directory } on-error={}
      :do { /file add name="#{disk}/adguard/rootfs" type=directory } on-error={}
      :do { /file add name="#{disk}/adguard/conf" type=directory } on-error={}
      :do { /file add name="#{disk}/adguard/work" type=directory } on-error={}
      :do { /file add name="#{disk}/adguard/tmp" type=directory } on-error={}

      /container/config/set registry-url=https://registry-1.docker.io tmpdir=#{disk}/adguard/tmp ram-high=256M

      :if ([:len [/interface/veth/find where name="veth-adguard"]] = 0) do={
        /interface/veth/add name=veth-adguard address=#{ip}/24 gateway=#{gw}
      }
      :if ([:len [/ip/address/find where interface="veth-adguard"]] = 0) do={
        /ip/address/add address=#{gw}/24 interface=veth-adguard comment="AdGuard gateway"
      }

      :if ([:len [/container/mounts/find where name="ADGUARD_CONF"]] = 0) do={
        /container/mounts/add name=ADGUARD_CONF src=#{disk}/adguard/conf dst=/opt/adguardhome/conf
      }
      :if ([:len [/container/mounts/find where name="ADGUARD_WORK"]] = 0) do={
        /container/mounts/add name=ADGUARD_WORK src=#{disk}/adguard/work dst=/opt/adguardhome/work
      }

      # On RouterOS older than 7.6 replace "mounts=" with "mountlists="
      :if ([:len [/container/find where name="#{name}"]] = 0) do={
        /container/add name=#{name} remote-image=adguard/adguardhome:latest interface=veth-adguard root-dir=#{disk}/adguard/rootfs mounts=ADGUARD_CONF,ADGUARD_WORK hostname=#{name} logging=yes start-on-boot=yes
      }

      # wait for image download + extract (max 5 min), then start
      :local t 0
      :while ([/container/get [find where name="#{name}"] status] != "stopped" && $t < 60) do={ :delay 5s; :set t ($t + 1) }
      /container/start [find where name="#{name}"]
      :put "Container started. Go back to the dashboard: Setup > Detect, then Finish setup."
    ROS
  end
end