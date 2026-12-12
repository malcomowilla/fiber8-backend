class AdguardController < ApplicationController
  set_current_tenant_through_filter

  before_action :set_tenant
  before_action :load_setting
  before_action { authorize! :manage, AdguardSetting }   # add this ability for admins in Ability

  rescue_from AdguardService::Error do |e|
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def set_tenant
    @account = Account.find_by(subdomain: request.headers['X-Subdomain'])
    return render json: { error: 'Invalid tenant' }, status: :not_found unless @account
    ActsAsTenant.current_tenant = @account
  end

  def settings
    render json: setting_json
  end

  def update_settings
    @setting.update!(params.permit(:nas_router_id, :disk, :platform_ip, :hotspot_cidr, :container_ip, :gateway_ip))
    render json: setting_json
  end

  def scripts
    render json: { device_mode: AdguardScripts.device_mode, install: AdguardScripts.install(@setting) }
  end

  def diagnose
    render json: { items: service.diagnose }
  end

  def apply_rules
    service.apply_rules!
    render json: { message: 'Router rules applied' }
  end

  def configure
    username = params[:username].to_s.strip
    password = params[:password].to_s
    return render json: { error: 'Username and a password of 8+ characters are required' }, status: :unprocessable_entity if username.blank? || password.length < 8
    service.configure!(username, password)
    @setting.update!(username: username, password: password, installed: true)
    render json: setting_json
  end

  def health
    render json: service.health
  end

  def container_action
    service.container_action(params[:op])
    render json: { message: "Container #{params[:op]} sent" }
  end

  def stats
    render json: service.stats
  end

  def clients
    render json: AdguardClient.order(:name)
  end

  def create_client
    c = AdguardClient.new(client_params)
    return render json: { error: c.errors.full_messages.to_sentence }, status: :unprocessable_entity unless c.save
    begin
      service.push_client!(c)
      render json: c, status: :created
    rescue AdguardService::Error => e
      c.destroy
      raise e
    end
  end

  def update_client
    c = AdguardClient.find(params[:id])
    attrs = client_params.except(:name)
    return render json: { error: c.errors.full_messages.to_sentence }, status: :unprocessable_entity unless c.update(attrs)
    service.push_client!(c)
    render json: c
  rescue AdguardService::Error => e
    c&.update_columns(sync_error: e.message)
    raise e
  end

  def destroy_client
    c = AdguardClient.find(params[:id])
    service.remove_client!(c)
    c.destroy
    render json: { message: 'Client removed' }
  end

  private

  def load_setting
    @setting = AdguardSetting.first_or_create!
  end

  def service
    AdguardService.new(@setting)
  end

  def setting_json
    @setting.as_json(except: [:password]).merge('has_credentials' => @setting.password.present?)
  end

  def client_params
    params.permit(:name, :identifier, :kind, :safe_search, :safe_browsing, :parental, :enforced, blocked_services: [])
  end
end