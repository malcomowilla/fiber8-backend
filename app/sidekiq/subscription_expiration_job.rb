class SubscriptionExpirationJob
  include Sidekiq::Job
  queue_as :default
  # sidekiq_options lock: :until_executed, lock_timeout: 0

  BLOCK_LIST  = 'aitechs_blocked_list'.freeze
  API_PORT    = 8728
  API_TIMEOUT = 5 # seconds - fail fast on dead routers

  def perform
    @failed_routers = {} # router_ip => true, reset per job run

    Account.find_each do |tenant|
      ActsAsTenant.with_tenant(tenant) do
        sync_radius_rejects(tenant)
        process_expired_subscriptions(tenant)
      end
    end
  end

  private

  # Add or remove the RADIUS Auth-Type Reject entry depending on plan expiry.
  def sync_radius_rejects(tenant)
    plan = tenant&.hotspot_and_dial_plan
    expired_pppoe = plan&.expiry.present? && plan.expiry <= Time.current

    Subscription.where(account_id: tenant.id).find_each do |subscription|
      next if subscription.ppoe_username.blank?

      begin
        if expired_pppoe
          RadCheck.find_or_create_by!(
            username: subscription.ppoe_username,
            radiusattribute: 'Auth-Type',
            account_id: subscription.account_id,
            op: ':=',
            value: 'Reject'
          )
        else
          RadCheck.where(
            username: subscription.ppoe_username,
            radiusattribute: 'Auth-Type',
            account_id: subscription.account_id,
            value: 'Reject'
          ).destroy_all
        end
      rescue StandardError => e
        Rails.logger.error(
          "SubscriptionExpirationJob: RADIUS update failed for subscription " \
          "##{subscription.id} (account ##{tenant.id}): #{e.class} - #{e.message}"
        )
      end
    end
  end

  def process_expired_subscriptions(tenant)
    to_block = []

    Subscription
      .where('expiration_date <= ?', Time.current)
      .where(account_id: tenant.id)
      .find_each do |subscription|
      begin
        Rails.logger.info "Subscription #{subscription.id} expired"
        subscription.update(status: 'blocked')

        next if subscription.invoice_expired_created_at.present?

        create_expiry_invoice(subscription)

        if online?(subscription)
          to_block << subscription
        else
          Rails.logger.info "User #{subscription.ppoe_username} (#{subscription.ip_address}) is offline, not blocking."
        end
      rescue StandardError => e
        Rails.logger.error("SubscriptionExpirationJob: error processing subscription ##{subscription.id}: #{e.class} - #{e.message}")
      end
    end

    block_on_routers(to_block, tenant) if to_block.any?
  end

  def create_expiry_invoice(subscription)
    package_price = Package.find_by(name: subscription.package_name, account_id: subscription.account_id)&.price

    SubscriberInvoice.create!(
      invoice_date: Time.current,
      invoice_number: generate_invoice_number,
      item: subscription.package_name,
      account_id: subscription.account_id,
      amount: package_price,
      status: 'unpaid',
      description: "Subscription invoice for => #{subscription.package_name}",
      due_date: subscription.expiration_date,
      subscriber_id: subscription.subscriber_id,
      subscription_id: subscription.id
    )
    subscription.update_column(:invoice_expired_created_at, Time.current)
  end

  def online?(subscription)
    RadAcct.where(
      acctstoptime: nil,
      framedprotocol: 'PPP',
      framedipaddress: subscription.ip_address,
      account_id: subscription.account_id
    ).where('acctupdatetime > ?', 3.minutes.ago).exists?
  end

  # One API connection per router, all subscriptions handled in that session.
  def block_on_routers(subscriptions, tenant)
    NasRouter.where(account_id: tenant.id).find_each do |router|
      router_ip = router.ip_address
      label     = router.name || router_ip

      if @failed_routers[router_ip]
        Rails.logger.info("Skipping blocks on router #{label}: already unreachable earlier in this run")
        next
      end

      begin
        RouterosApiClient.open(
          router_ip, router.username, router.password,
          port: API_PORT, timeout: API_TIMEOUT
        ) do |api|
          # Fetch what's already blocked so we don't create duplicate entries
          already_blocked = api
            .print('/ip/firewall/address-list', ["?list=#{BLOCK_LIST}"], proplist: %w[address])
            .map { |row| row['address'] }

          subscriptions.each do |subscription|
            ip = subscription.ip_address.to_s
            next if ip.blank? || already_blocked.include?(ip)

            begin
              api.talk([
                '/ip/firewall/address-list/add',
                "=list=#{BLOCK_LIST}",
                "=address=#{ip}",
                "=comment=#{subscription.ppoe_username}"
              ])
              already_blocked << ip
              Rails.logger.info "Blocked #{subscription.ppoe_username} (#{ip}) on router #{label}."
            rescue RouterosApiClient::ApiError => e
              Rails.logger.info "Failed to block #{subscription.ppoe_username} (#{ip}) on router #{label}: #{e.message}"
            end
          end
        end
      rescue RouterosApiClient::ApiError => e
        if e.message.start_with?('Cannot reach') || e.message.include?('too long') || e.message.include?('Connection closed')
          @failed_routers[router_ip] = true
          Rails.logger.info("Router #{label} unreachable (#{e.message}), skipping it for the rest of this run")
        else
          Rails.logger.info("API error on router #{label}: #{e.message}")
        end
      rescue StandardError => e
        Rails.logger.info("Failed block sweep on router #{label}: #{e.message}")
      end
    end
  end

  def generate_invoice_number
    "CUST#{rand(100..999)}"
  end
end