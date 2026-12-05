# Paybill payments whose account number matched no customer. Not tenant-scoped on purpose:
# the system admin allocates them manually.
class CollectorUnmatchedPayment < ApplicationRecord
  validates :reference, :amount, presence: true
end