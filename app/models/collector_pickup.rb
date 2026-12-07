class CollectorPickup < ApplicationRecord
  acts_as_tenant :account
  belongs_to :collector_building
  STATUSES = %w[pending done missed].freeze
  validates :status, inclusion: { in: STATUSES }
end