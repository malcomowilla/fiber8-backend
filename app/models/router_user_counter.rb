class RouterUserCounter < ApplicationRecord
  acts_as_tenant :account
end


