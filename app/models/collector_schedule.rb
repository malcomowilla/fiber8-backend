class CollectorSchedule < ApplicationRecord
  acts_as_tenant :account
  belongs_to :collector_building
end

