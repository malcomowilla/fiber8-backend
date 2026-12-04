# app/controllers/hotspot_loyalty_settings_controller.rb
class HotspotLoyaltySettingsController < ApplicationController
  set_current_tenant_through_filter
  before_action :set_tenant

  def set_tenant
    host = request.headers['X-Subdomain']
    @account = Account.find_by(subdomain: host)
    ActsAsTenant.current_tenant = @account
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Invalid tenant' }, status: :not_found
  end

  def show
    setting = HotspotLoyaltySetting.find_or_initialize_by(account_id: @account.id)
    render json: serialize(setting)
  end

  

  def update
    setting = HotspotLoyaltySetting.find_or_initialize_by(account_id: @account.id)
    setting.assign_attributes(loyalty_params)
    if setting.save
      render json: serialize(setting)
    else
      render json: { errors: setting.errors.full_messages }, status: :unprocessable_entity
    end
  end





  def rewards
  render json: reward_rows
end

def update_rewards
  items = params.permit(rewards: [:id, :loyalty_redeemable, :loyalty_points_cost])[:rewards] || []
  items.each do |r|
    pkg = HotspotPackage.find_by(id: r[:id], account_id: @account.id) or next
    cost = r[:loyalty_points_cost].presence&.to_i
    pkg.update_columns(
      loyalty_redeemable: ActiveModel::Type::Boolean.new.cast(r[:loyalty_redeemable]),
      loyalty_points_cost: (cost && cost > 0 ? cost : nil)
    )
  end
  render json: reward_rows
end

  private



  def reward_rows
  HotspotPackage.where(account_id: @account.id)
                .where(enable_free_trial: [false, nil]).order(:price)
                .map { |p| { id: p.id, name: p.name, price: p.price.to_i,
                             valid: "#{p.validity} #{p.validity_period_units}",
                             loyalty_redeemable: p.loyalty_redeemable,
                             loyalty_points_cost: p.loyalty_points_cost } }
end


  def loyalty_params
    params.permit(:enabled, :earn_rate_percent, :max_points,
      :expire_after_days, :expire_warning_days, :expire_min_balance)
  end

  def serialize(setting)
    {
      enabled: setting.enabled,
      earn_rate_percent: setting.earn_rate_percent,
      max_points: setting.max_points,
      expire_after_days: setting.expire_after_days,
      expire_warning_days: setting.expire_warning_days,
      expire_min_balance: setting.expire_min_balance
    }
  end
end