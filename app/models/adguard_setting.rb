class AdguardSetting < ApplicationRecord
  acts_as_tenant(:account)
  belongs_to :nas_router, optional: true
end


