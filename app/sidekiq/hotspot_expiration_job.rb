class HotspotExpirationJob
  include Sidekiq::Job

  queue_as :default

  sidekiq_options lock: :until_executed, lock_timeout: 0

  SSH_CONNECT_TIMEOUT = 5 # seconds - fail fast instead of hanging on a dead router

  API_TIMEOUT = 5 # seconds - fail fast instead of hanging on a dead router
  API_PORT    = 8728


  def perform
    @failed_routers = {} # router_ip => true, reset per job run

    Account.find_each do |tenant|
      ActsAsTenant.with_tenant(tenant) do
        process_expired_vouchers(tenant)
        process_hotspot_plan_expiry(tenant)
      end
    end
  end

  private

  def process_expired_vouchers(tenant)
    expired_vouchers = HotspotVoucher
      .where('expiration < ?', Time.current)
      .where(account_id: tenant.id)
      .where.not(status: 'expired')

    codes_to_logout = []

    expired_vouchers.find_each do |voucher|
      begin
        voucher.update_column(:status, 'expired')

        if voucher.used_voucher && voucher.sms_sent_at.nil?
          send_expiration_sms(voucher, tenant)
          voucher.update!(sms_sent_at: Time.current)
        end

        codes_to_logout << voucher.voucher if voucher.voucher.present?
      rescue StandardError => e
        Rails.logger.error(
          "HotspotExpirationJob: failed processing voucher ##{voucher.id} " \
          "(account ##{tenant.id}): #{e.class} - #{e.message}"
        )
      end
    end

    logout_hotspot_users(codes_to_logout, tenant) if codes_to_logout.any?
  end

  def process_hotspot_plan_expiry(tenant)
    hotspot_subscriptions = HotspotVoucher.where(account_id: tenant.id)

    hotspot_subscriptions.find_each do |subscription|
      next unless subscription.voucher.present?

      begin
        plan = tenant&.hotspot_and_dial_plan
        expired_hotspot = plan&.expiry.present? && plan.expiry <= Time.current

        if expired_hotspot
          RadCheck.find_or_create_by!(
            username: subscription.voucher,
            radiusattribute: 'Auth-Type',
            account_id: subscription.account_id,
            op: ':=',
            value: 'Reject'
          )
        else
          RadCheck.where(
            username: subscription.voucher,
            account_id: subscription.account_id,
            radiusattribute: 'Auth-Type',
            value: 'Reject'
          ).destroy_all
        end
      rescue StandardError => e
        Rails.logger.error(
          "HotspotExpirationJob: RADIUS update failed for voucher " \
          "##{subscription.id} (account ##{tenant.id}): #{e.class} - #{e.message}"
        )
      end
    end
  end

  def calculate_expiration_voucher(package, voucher_created, account_id)
    hotspot_package = HotspotPackage.find_by(name: package, account_id: account_id)
    return unless hotspot_package

    expiration_time = if hotspot_package.validity.present? && hotspot_package.validity_period_units.present?
      case hotspot_package.validity_period_units.downcase
      when 'days'    then Time.current + hotspot_package.validity.days
      when 'hours'   then Time.current + hotspot_package.validity.hours
      when 'minutes' then Time.current + hotspot_package.validity.minutes
      else nil
      end
    end

    if expiration_time.present?
      voucher_created.update(expiration: expiration_time)
    end

    { expiration: expiration_time }
  end

  # Logs expired vouchers out on EVERY router of the tenant, not just the one
  # the package name resolves to. Package names can repeat across routers
  # (e.g. "monthly unlimited" on two routers), so find_by(name:) can point at
  # the wrong router and leave the customer online. Removing a user that isn't
  # active on a router is a harmless no-op, and one SSH session per router
  # handles all the codes at once.
   def logout_hotspot_users(codes, tenant)
    safe_codes = codes.map { |c| c.to_s.gsub(/[^A-Za-z0-9_\-]/, '') }.reject(&:blank?).uniq
    return if safe_codes.empty?

    NasRouter.where(account_id: tenant.id).find_each do |router|
      router_ip = router.ip_address
      label     = router.name || router_ip

      if @failed_routers[router_ip]
        Rails.logger.info("Skipping logouts on router #{label}: already unreachable earlier in this run")
        next
      end

      begin
        RouterosApiClient.open(
          router_ip, router.username, router.password,
          port: API_PORT, timeout: API_TIMEOUT
        ) do |api|
          # One call to fetch all active sessions, then remove the matching ones.
          active = api.print('/ip/hotspot/active', [], proplist: %w[.id user])
          ids    = active.select { |row| safe_codes.include?(row['user']) }.map { |row| row['.id'] }

          ids.each do |id|
            begin
              api.talk(['/ip/hotspot/active/remove', "=.id=#{id}"])
            rescue RouterosApiClient::ApiError => e
              # session may have already ended between print and remove
              Rails.logger.info("Router #{label}: could not remove session #{id}: #{e.message}")
            end
          end

          Rails.logger.info("Logout sweep done on router #{label}: #{ids.size} active session(s) removed for #{safe_codes.size} expired voucher(s)")
        end
      rescue RouterosApiClient::ApiError => e
        # Covers: cannot reach host/port, login failure, timeout, connection closed
        if e.message.start_with?('Cannot reach') || e.message.include?('too long') || e.message.include?('Connection closed')
          @failed_routers[router_ip] = true
          Rails.logger.info("Router #{label} unreachable (#{e.message}), skipping it for the rest of this run")
        else
          Rails.logger.info("API error on router #{label}: #{e.message}")
        end
      rescue StandardError => e
        Rails.logger.info("Failed logout sweep on router #{label}: #{e.message}")
      end
    end
  end





  def send_expiration_sms(voucher, tenant)
    provider = tenant&.sms_provider_setting.present? && tenant.sms_provider_setting&.sms_provider

    case provider
    when 'Owitech Bulk SMS'
      message = render_expiration_message(tenant, voucher)
      TenantSidekiqService.send_sms(voucher.phone, message, tenant.id)
    when 'TextSms'
      send_expiration_text_sms(voucher.phone, voucher, tenant)
    when 'SMS leopard'
      send_expiration(voucher.phone, voucher, tenant)
    when 'Talk Sasa'
      send_expiration_talksasa(voucher.phone, voucher, tenant)
    else
      Rails.logger.info "No valid SMS provider configured for account #{tenant.id}"
    end
  end

  def send_expiration_talksasa(phone_number, voucher, tenant)
    formatted_phone_number = "254#{phone_number.gsub(/\A0/, '')}"

    sms_setting = tenant&.sms_setting
    api_key = sms_setting&.api_key
    sender_id = sms_setting&.sender_id

    original_message = render_expiration_message(tenant, voucher)

    uri = URI.parse("https://bulksms.talksasa.com/api/v3/sms/send")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(uri.request_uri)
    request["Authorization"] = "Bearer #{api_key}"
    request["Content-Type"] = "application/json"
    request["Accept"] = "application/json"
    request.body = {
      recipient: formatted_phone_number,
      sender_id: sender_id,
      type: "plain",
      message: original_message
    }.to_json

    begin
      response = http.request(request)
      Rails.logger.info "TalkSasa Response: #{response.body}"

      if response.is_a?(Net::HTTPSuccess)
        sms_data = JSON.parse(response.body)
        sms_status = sms_data['status']

        SystemAdminSm.create!(
          user: phone_number,
          message: original_message,
          status: sms_status,
          date: Time.current,
          system_user: 'system',
          account_id: tenant.id,
          sms_provider: 'Talk Sasa'
        )
        Rails.logger.info "Sent message successfully with talk sasa"
      else
        Rails.logger.info "Failed to send SMS with talk sasa: #{response.code} - #{response.body}"
      end
    rescue StandardError => e
      Rails.logger.error "TalkSasa SMS error for account #{tenant.id}: #{e.class} - #{e.message}"
    end
  end

  def send_expiration(phone_number, voucher, tenant)
    api_key = nil
    api_secret = nil
    sms_setting = tenant&.sms_setting

    if sms_setting&.sms_provider == 'SMS leopard'
      api_key = sms_setting.api_key
      api_secret = sms_setting.api_secret
    end

    original_message = render_expiration_message(tenant, voucher)
    sender_id = "SMS_TEST"
    uri = URI("https://api.smsleopard.com/v1/sms/send")
    params = {
      username: api_key,
      password: api_secret,
      message: original_message,
      destination: phone_number,
      source: sender_id
    }
    uri.query = URI.encode_www_form(params)

    begin
      response = Net::HTTP.get_response(uri)
      handle_sms_leopard_response(response, original_message, phone_number, tenant)
    rescue StandardError => e
      Rails.logger.error "SMS Leopard error for account #{tenant.id}: #{e.class} - #{e.message}"
    end
  end

  def send_expiration_text_sms(phone_number, voucher, tenant)
    api_key = nil
    partnerID = nil
    shortcode = nil
    sms_setting = tenant&.sms_setting

    if sms_setting&.sms_provider == 'TextSms'
      api_key = sms_setting.api_key
      partnerID = sms_setting.partnerID
      shortcode = sms_setting.sender_id
    end

    original_message = render_expiration_message(tenant, voucher)
    uri = URI("https://sms.textsms.co.ke/api/services/sendsms")
    params = {
      apikey: api_key,
      message: original_message,
      mobile: phone_number,
      partnerID: partnerID,
      shortcode: shortcode
    }
    uri.query = URI.encode_www_form(params)

    begin
      response = Net::HTTP.get_response(uri)
      handle_textsms_response(response, original_message, phone_number, tenant)
    rescue StandardError => e
      Rails.logger.error "TextSms error for account #{tenant.id}: #{e.class} - #{e.message}"
    end
  end

  def handle_textsms_response(response, message, phone_number, tenant)
    sms_recipient = phone_number
    sms_status = nil

    if response.is_a?(Net::HTTPSuccess)
      begin
        sms_data = JSON.parse(response.body)
        sms_recipient = sms_data.dig('responses', 0, 'mobile') || phone_number
        sms_status = sms_data.dig('responses', 0, 'response-description')
        Rails.logger.info "Recipient: #{sms_recipient}, Status: #{sms_status}"
      rescue JSON::ParserError => e
        Rails.logger.error "TextSms: failed to parse response body: #{e.message}"
        sms_status = 'parse_error'
      end
    else
      Rails.logger.error "Failed to send message: #{response.body}"
      sms_status = "http_error_#{response.code}"
    end

    SystemAdminSm.create!(
      user: sms_recipient,
      message: message,
      status: sms_status,
      date: Time.current,
      system_user: 'system',
      sms_provider: 'Text Sms',
      account_id: tenant.id
    )
  end

  def handle_sms_leopard_response(response, message, phone_number, tenant)
    sms_recipient = phone_number
    sms_status = nil

    if response.is_a?(Net::HTTPSuccess)
      begin
        sms_data = JSON.parse(response.body)
        sms_recipient = sms_data.dig('responses', 0, 'mobile') || phone_number
        sms_status = sms_data.dig('responses', 0, 'response-description')
        Rails.logger.info "Recipient: #{sms_recipient}, Status: #{sms_status}"
      rescue JSON::ParserError => e
        Rails.logger.error "SMS Leopard: failed to parse response body: #{e.message}"
        sms_status = 'parse_error'
      end
    else
      Rails.logger.error "Failed to send message: #{response.body}"
      sms_status = "http_error_#{response.code}"
    end

    SystemAdminSm.create!(
      user: sms_recipient,
      message: message,
      status: sms_status,
      date: Time.current,
      system_user: 'system',
      sms_provider: 'SMS leopard',
      account_id: tenant.id
    )
  end

  def render_expiration_message(tenant, voucher)
    template = HotspotSmsTemplate.find_by(account_id: tenant.id,
    category: 'expiration', active: true)
    data = {
      customer_phone: voucher.phone,
      voucher_code: voucher.voucher,
      plan_name: voucher.package,
      company_name: tenant.company_setting&.company_name
    }
    template ? template.render(data) : "Hello, your voucher #{voucher.voucher} is expired renew now to stay connected."
  end
end