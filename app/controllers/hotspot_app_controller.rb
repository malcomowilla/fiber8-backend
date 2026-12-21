class HotspotAppController < ApplicationController
  set_current_tenant_through_filter
  before_action :authenticate_app!, except: :login

  # ── public ───────────────────────────────────────────────────────────

  # POST /api/app/login { phone, device_id, platform, account_id? }
  # No tenant yet: the tenant is found from the phone number.
  def login
    key = "app_login:#{request.remote_ip}"
    attempts = Rails.cache.read(key).to_i
    return render json: { error: 'Too many attempts. Try again in a few minutes.' }, status: 429 if attempts >= 10
    Rails.cache.write(key, attempts + 1, expires_in: 10.minutes)

    phone = canonical_phone(params[:phone])
    return render json: { error: 'Enter a valid phone number' }, status: :unprocessable_entity unless phone
    return render json: { error: 'Device id missing' }, status: :unprocessable_entity if params[:device_id].blank?

    candidates = candidates_for(phone)
    found = accounts_for(candidates)
    if found.empty?
      return render json: {
        error: "We couldn't find any purchase for this number. Buy a package from the hotspot page first, then sign in."
      }, status: :not_found
    end

    allowed = found.reject { |a| HotspotBlockedNumber.blocked?(a.id, phone: phone, mac: nil) }
    if allowed.empty?
      return render json: { error: 'This number cannot use hotspot access on this network. Please contact support.' },
                    status: :forbidden
    end

    account =
      if allowed.size == 1
        allowed.first
      elsif params[:account_id].present?
        allowed.find { |a| a.id.to_s == params[:account_id].to_s }
      end

    unless account
      if params[:account_id].blank?
        # Same number at several ISPs: let the customer tap their network.
        return render json: { choose: allowed.map { |a| { id: a.id, name: isp_name(a) } } }
      end
      return render json: { error: 'Please choose your network again' }, status: :unprocessable_entity
    end

    ActsAsTenant.with_tenant(account) do
      _record, token = HotspotAppSession.issue!(
        phone: phone, device_id: params[:device_id].to_s, platform: params[:platform].to_s.first(20)
      )
      render json: {
        token: token,
        phone: phone,
        name: customer_name(candidates),
        subdomain: account.subdomain,
        domain: platform_domain_for(account),
        company: isp_name(account)
      }
    end
  end

  # ── authenticated (tenant comes from the token) ──────────────────────

  def logout
    @app_session.destroy
    head :no_content
  end

  def fcm_token
    @app_session.update!(fcm_token: params[:fcm_token].presence)
    head :no_content
  end

  # POST /api/app/locate { ip }
  # Tells the app which router to use. The customer never chooses.
  #   on_wifi: true  -> this phone is currently connected through that router
  #   on_wifi: false -> router comes from the customer's own purchase history
  def locate
    ip = params[:ip].to_s
    hit = nil

    if ip.match?(/\A\d{1,3}(\.\d{1,3}){3}\z/)
      NasRouter.all.each do |nas|
        client = nil
        begin
          client = RouterosApiClient.new(nas.ip_address, nas.username.to_s, nas.password.to_s, timeout: 3)
          client.connect
          reply = client.talk(['/ip/hotspot/host/print', "?address=#{ip}"])
          row = reply.find { |s| s.first == '!re' }
          hit = { name: nas.name, mac: sentence_to_hash(row)['mac-address'].to_s.upcase } if row
        rescue StandardError => e
          Rails.logger.info "app locate: router #{nas.ip_address}: #{e.class} #{e.message}"
        ensure
          client&.close
        end
        break if hit
      end
    end

    if hit
      render json: { router: hit[:name], mac: hit[:mac], on_wifi: true }
    else
      render json: { router: home_router_name, mac: nil, on_wifi: false }
    end
  end

  # GET /api/app/dashboard
  def dashboard
    vouchers = HotspotVoucher.where(phone: @candidates)
    active = vouchers.where.not(status: 'expired')
                     .where('expiration IS NULL OR expiration > ?', Time.current)
                     .order(created_at: :desc).first

    revenues = HotspotMpesaRevenue.where(phone_number: @candidates, status: 'Completed')
    point = HotspotLoyaltyPoint.where(phone: @candidates).order(balance: :desc).first
    loyalty_on = HotspotLoyaltySetting.first&.enabled ? true : false

    render json: {
      phone: @phone,
      name: point&.name.presence || customer_name(@candidates),
      total_spent: revenues.sum(:amount).to_f,
      purchase_count: revenues.count,
      last_purchase_at: revenues.maximum(:created_at)&.iso8601,
      tv_devices: tv_bindings.count,
      loyalty: { enabled: loyalty_on, balance: point&.balance.to_i },
      active: active && {
        package: active.package,
        voucher: active.voucher,
        expires_at: active.expiration&.iso8601
      }
    }
  end

  # GET /api/app/purchases
  def purchases
    payments = HotspotMpesaRevenue.includes(:hotspot_voucher)
                                  .where(phone_number: @candidates, status: 'Completed')
                                  .order(created_at: :desc).limit(60)
    vouchers = HotspotVoucher.where(phone: @candidates).order(created_at: :desc).limit(60)

    render json: {
      payments: payments.map do |r|
        tv = r.payment_type == 'tv_plan'
        {
          kind: tv ? 'tv' : 'hotspot',
          package: tv ? (r.device_name.presence || 'TV plan') : r.hotspot_voucher&.package,
          amount: r.amount.to_f,
          paid_at: r.created_at&.iso8601,
          reference: r.reference,
          voucher: tv ? nil : r.hotspot_voucher&.voucher
        }
      end,
      vouchers: vouchers.map do |v|
        {
          code: v.voucher, package: v.package, status: v.status,
          expires_at: v.expiration&.iso8601, login_by: v.login_by
        }
      end
    }
  end

  # GET /api/app/tv_devices
  def tv_devices
    list = tv_bindings.order(created_at: :desc).to_a
    online = online_macs_by_router(list.map(&:router_id))

    render json: list.map { |d|
      expiry = Time.zone.parse(d.expiry.to_s)
      {
        id: d.id, name: d.name, mac: d.mac.to_s.upcase, plan: d.package, plan_id: d.tv_plan_id,
        status: d.status, expiry: expiry&.iso8601,
        active: d.status.to_s == 'active' && (expiry.nil? || expiry > Time.current),
        online: (online[d.router_id] || []).include?(d.mac.to_s.upcase.tr('-', ':'))
      }
    }
  end

  private

  def authenticate_app!
    token = request.headers['Authorization'].to_s.delete_prefix('Bearer ').strip
    session = token.present? ? ActsAsTenant.without_tenant { HotspotAppSession.authenticate(token) } : nil
    return render json: { error: 'Please sign in again' }, status: :unauthorized unless session

    ActsAsTenant.current_tenant = session.account
    @app_session = session
    @phone = session.phone
    @candidates = candidates_for(@phone)
    if session.last_seen_at.nil? || session.last_seen_at < 10.minutes.ago
      session.update_column(:last_seen_at, Time.current)
    end
  end

  # The router this customer belongs to, worked out from their own data:
  # their latest purchase -> package -> nas_router.
  def home_router_name
    return NasRouter.first.name if NasRouter.count == 1

    HotspotVoucher.where(phone: @candidates).includes(:hotspot_package)
                  .order(created_at: :desc).limit(5).each do |v|
      pkg = v.hotspot_package || HotspotPackage.find_by(name: v.package)
      return pkg.nas_router if pkg&.nas_router.present?
    end

    last_pkg = HotspotLoyaltyPoint.where(phone: @candidates).order(last_purchase_at: :desc).pick(:last_package)
    if last_pkg.present?
      name = HotspotPackage.find_by(name: last_pkg)&.nas_router
      return name if name.present?
    end

    rid = IpBinding.where(phone: @candidates).order(created_at: :desc).pick(:router_id)
    NasRouter.find_by(id: rid)&.name if rid
  end

  # Accounts (ISPs) that know this phone number. Runs outside tenant scope.
  def accounts_for(candidates)
    ids = ActsAsTenant.without_tenant do
      HotspotVoucher.where(phone: candidates).distinct.pluck(:account_id) +
        HotspotMpesaRevenue.where(phone_number: candidates).distinct.pluck(:account_id) +
        HotspotLoyaltyPoint.where(phone: candidates).distinct.pluck(:account_id) +
        IpBinding.where(phone: candidates).distinct.pluck(:account_id)
    end
    Account.where(id: ids.compact.uniq).to_a
  end

  def isp_name(account)
    name = ActsAsTenant.without_tenant { CompanySetting.find_by(account_id: account.id)&.company_name }
    name.presence || account.subdomain
  end

  # Same rule as hotspot_portal_url in HotspotVouchersController
  def platform_domain_for(account)
    account.respond_to?(:platform_domain) && account.platform_domain.present? ? account.platform_domain : 'aitechs.co.ke'
  end

  def canonical_phone(raw)
    digits = raw.to_s.gsub(/\D/, '')
    digits.length >= 9 ? "0#{digits[-9..]}" : nil
  end

  def candidates_for(phone)
    last9 = phone.to_s.gsub(/\D/, '')[-9..]
    ["0#{last9}", "254#{last9}", "+254#{last9}", last9]
  end

  def customer_name(c)
    HotspotMpesaRevenue.where(phone_number: c).where.not(name: [nil, ''])
                       .order(created_at: :desc).pick(:name)
  end

  def tv_bindings
    IpBinding.where(phone: @candidates)
             .where("source = 'tv_plan_purchase' OR tv_plan_id IS NOT NULL")
  end

  def online_macs_by_router(router_ids)
    router_ids.compact.uniq.each_with_object({}) do |rid, out|
      nas = NasRouter.find_by(id: rid)
      next unless nas

      out[rid] = Rails.cache.fetch("app_online_macs_#{rid}", expires_in: 15.seconds) do
        client = nil
        begin
          client = RouterosApiClient.new(nas.ip_address, nas.username.to_s, nas.password.to_s, timeout: 3)
          client.connect
          client.talk(['/ip/hotspot/host/print', '=.proplist=mac-address'])
                .select { |s| s.first == '!re' }
                .map { |s| sentence_to_hash(s)['mac-address'].to_s.upcase }
        rescue StandardError => e
          Rails.logger.warn "app online macs #{nas.ip_address}: #{e.message}"
          []
        ensure
          client&.close
        end
      end
    end
  end

  def sentence_to_hash(sentence)
    sentence.each_with_object({}) do |word, hash|
      next unless word.start_with?('=')
      key, value = word[1..].split('=', 2)
      hash[key] = value
    end
  end
end