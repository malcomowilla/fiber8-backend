class HotspotPackage < ApplicationRecord
  acts_as_tenant(:account)
  after_commit :clear_cache
has_many :hotspot_vouchers

ROUTER_SYNC_FIELDS = %w[
    name upload_limit download_limit validity validity_period_units
    shared_users idle_timeout_seconds nas_router
  ].freeze


  before_update :mark_not_synced,
                if: -> { (changed & ROUTER_SYNC_FIELDS).any? && !sync_status_changed? }



def clear_cache
   Rails.cache.delete("hotspot_packages_index_#{account.id}")
 end

# validates :name, presence: true, uniqueness: true

def valid_from_formatted
  format_for_mikrotik(object.valid_from)
end

def valid_until_formatted
  format_for_mikrotik(object.valid_until)
end

private

def format_for_mikrotik(datetime)
  return '' unless datetime.present?

  seconds_diff = (datetime - Time.current).to_i

  days = seconds_diff / (60 * 60 * 24)
  hours = (seconds_diff % (60 * 60 * 24)) / (60 * 60)
  minutes = (seconds_diff % (60 * 60)) / 60
  seconds = seconds_diff % 60

  "#{days} #{format('%02d', hours)}:#{format('%02d', minutes)}:#{format('%02d', seconds)}"
end



 def mark_not_synced
    self.sync_status = 'not_synced'
  end

end
