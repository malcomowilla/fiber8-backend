class HotspotAppSession < ApplicationRecord
  acts_as_tenant :account

  def self.digest(token)
    Digest::SHA256.hexdigest(token.to_s)
  end

  # One session per phone+device; logging in again rotates the token.
  def self.issue!(phone:, device_id:, platform: nil)
    token = SecureRandom.urlsafe_base64(32)
    record = find_or_initialize_by(phone: phone, device_id: device_id)
    record.assign_attributes(token_digest: digest(token), platform: platform, last_seen_at: Time.current)
    record.save!
    [record, token]
  end

  def self.authenticate(token)
    find_by(token_digest: digest(token))
  end
end