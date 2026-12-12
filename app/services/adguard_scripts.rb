class AdguardScripts
  def self.device_mode
    <<~ROS
      # Step 1 - enable container mode (one time per router)
      /system/device-mode/update container=yes
      # RouterOS now says: "update: please activate by turning power off or pressing reset button or mode button in 5m00s"
      # Within 5 minutes you MUST press the reset button (short press) or unplug power for 5 seconds and plug it back in.
      # A software reboot (/system/reboot) does NOT activate it.
      # Do NOT hold the reset button for 5+ seconds, that factory-resets the router.
    ROS
  end

  def self.install(s)
    disk = s.disk.presence || 'usb1'
    ip   = s.container_ip
    gw   = s.gateway_ip
    <<~ROS
      # Step 2 - AdGuard Home installer. Requires container package + container mode.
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
      :if ([:len [/container/find where name="AdGuardHome"]] = 0) do={
        /container/add name=AdGuardHome remote-image=adguard/adguardhome:latest interface=veth-adguard root-dir=#{disk}/adguard/rootfs mounts=ADGUARD_CONF,ADGUARD_WORK hostname=AdGuardHome logging=yes start-on-boot=yes
      }

      # wait for image download + extract (max 5 min), then start
      :local t 0
      :while ([/container/get [find where name="AdGuardHome"] status] != "stopped" && $t < 60) do={ :delay 5s; :set t ($t + 1) }
      /container/start [find where name="AdGuardHome"]
      :put "Container started. Go back to the dashboard, run Checks, then Apply router rules."
    ROS
  end
end

