class AdguardClient < ApplicationRecord
  acts_as_tenant(:account)
  validates :name, :identifier, presence: true
  validates :name, uniqueness: true
  validates :identifier, format: { with: /\A\d{1,3}(\.\d{1,3}){3}(\/\d{1,2})?\z/, message: 'must be an IPv4 address or CIDR' }
end


