# Forgot password for collector admins. Public (no login), so every step is throttled and the
# answer never reveals whether an account exists. The code is sent to the email on the account.
class CollectorPasswordResetsController < ApplicationController
  skip_before_action :verify_authenticity_token, raise: false
  skip_before_action :enforce_ip_allowlist, raise: false

  CODE_TTL = 15.minutes
  RESEND_AFTER = 60.seconds
  MAX_ATTEMPTS = 5
  MAX_PER_USER_PER_HOUR = 5
  MAX_PER_IP_PER_HOUR = 10
  GENERIC = "If that email is registered, we have sent a code to it."

  # POST /api/collector/password/forgot   { identifier }  (the account's email)
  def create
    user = find_user(params[:identifier])
    if user && allowed_to_send?(user)
      code = format("%06d", SecureRandom.random_number(1_000_000))
      user.update_columns(reset_code_digest: digest(user, code), reset_code_sent_at: Time.current, reset_attempts: 0)
      send_code_email(user, code)
    end
    render json: { message: GENERIC }
  end

  # POST /api/collector/password/reset   { identifier, code, password }
  def update
    password = params[:password].to_s
    if password.length < 8
      return render json: { error: "Password must be at least 8 characters." }, status: :unprocessable_entity
    end

    user = find_user(params[:identifier])
    bad = { error: "That code is wrong or has expired. Request a new one." }

    valid_window = user && user.reset_code_digest.present? && user.reset_code_sent_at &&
                   user.reset_code_sent_at > CODE_TTL.ago && user.reset_attempts < MAX_ATTEMPTS
    return render json: bad, status: :unprocessable_entity unless valid_window

    unless ActiveSupport::SecurityUtils.secure_compare(digest(user, params[:code].to_s.strip), user.reset_code_digest)
      user.increment!(:reset_attempts)
      return render json: bad, status: :unprocessable_entity
    end

    ActsAsTenant.with_tenant(user.account) do
      user.update!(
        password: password, password_confirmation: password, password_changed_at: Time.current,
        reset_code_digest: nil, reset_code_sent_at: nil, reset_attempts: 0
      )
    end
    render json: { message: "Password changed. You can log in now." }
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.record.errors.full_messages.to_sentence }, status: :unprocessable_entity
  end

  private

  def find_user(raw)
    email = raw.to_s.strip.downcase
    return nil unless email.match?(URI::MailTo::EMAIL_REGEXP)

    ActsAsTenant.without_tenant { User.find_by(email: email, role: "collector_admin") }
  end

  # a failed email must not change the answer the browser sees, or it would reveal which emails exist
  def send_code_email(user, code)
    EmailConfiguration.configure(user.account, ENV["SYSTEM_ADMIN_EMAIL"])
    CollectorPasswordMailer.reset_code(user, code).deliver_now
  rescue StandardError => e
    Rails.logger.error "Collector reset email failed for user #{user.id}: #{e.class} #{e.message}"
  end

  # one code per minute, a few per hour per account, and a cap per IP so nobody can spam mailboxes
  def allowed_to_send?(user)
    return false if user.reset_code_sent_at && user.reset_code_sent_at > RESEND_AFTER.ago

    bump("collector_reset_user:#{user.id}", MAX_PER_USER_PER_HOUR) &&
      bump("collector_reset_ip:#{request.remote_ip}", MAX_PER_IP_PER_HOUR)
  end

  def bump(key, limit)
    count = Rails.cache.read(key).to_i
    return false if count >= limit

    Rails.cache.write(key, count + 1, expires_in: 1.hour)
    true
  end

  def digest(user, code)
    OpenSSL::HMAC.hexdigest("SHA256", Rails.application.secret_key_base, "reset:#{user.id}:#{code}")
  end
end