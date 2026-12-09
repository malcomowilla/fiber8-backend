# Profile for the signed-in collector admin: view account details, change username, change password.
# Tenant comes from the logged-in collector (ActsAsTenant), so nothing here is scoped by account_id.
class CollectorProfileController < ApplicationController
  before_action :require_collector_login   # <- ASSUMPTION: use the same before_action as CollectorDashboardController

  PASSWORD_PAUSE = 24.hours

  # GET /api/collector/profile
  def show
    render json: profile_json
  end

  # PATCH /api/collector/profile   { username, current_password }
  def update
    user = current_collector                # <- ASSUMPTION: same helper the other collector controllers use
    unless user.authenticate(params[:current_password].to_s)
      return render json: { error: "Current password is wrong." }, status: :unprocessable_entity
    end

    username = params[:username].to_s.strip
    return render json: { error: "Username cannot be blank." }, status: :unprocessable_entity if username.blank?

    user.update!(username: username)
    render json: profile_json
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.record.errors.full_messages.to_sentence }, status: :unprocessable_entity
  end

  # POST /api/collector/profile/password   { current_password, password, password_confirmation }
  def change_password
    user = current_collector
    unless user.authenticate(params[:current_password].to_s)
      return render json: { error: "Current password is wrong." }, status: :unprocessable_entity
    end

    password = params[:password].to_s
    if password.length < 8
      return render json: { error: "Password must be at least 8 characters." }, status: :unprocessable_entity
    end
    if password != params[:password_confirmation].to_s
      return render json: { error: "The two new passwords do not match." }, status: :unprocessable_entity
    end

    user.update!(password: password, password_confirmation: password, password_changed_at: Time.current)
    render json: profile_json.merge(message: "Password changed.")
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.record.errors.full_messages.to_sentence }, status: :unprocessable_entity
  end

  private

  def profile_json
    user = current_collector
    account = user.account
    paused_until = user.password_changed_at && (user.password_changed_at + PASSWORD_PAUSE)

    {
      username: user.username,
      email: user.email,
      company: account.company_name,   # <- ASSUMPTION: column name on Account
      phone: account.phone_number,     # <- ASSUMPTION: payout phone column on Account
      withdrawalsPausedUntil: paused_until && paused_until > Time.current ? paused_until : nil
    }
  end
end