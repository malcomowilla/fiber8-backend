class RouterDailyUsage < ApplicationRecord
  acts_as_tenant :account
end
