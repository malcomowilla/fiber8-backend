class AdguardSetting < ApplicationRecord
  acts_as_tenant(:account)
  belongs_to :nas_router, optional: true

  # nat    = platform reaches AdGuard through a dst-nat port on the router (default)
  # direct = platform can route straight to the container IP
  validates :access_mode, inclusion: { in: %w[nat direct] }
end