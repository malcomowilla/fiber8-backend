class HotspotAppNotification < ApplicationRecord
  acts_as_tenant :account

  validates :title, presence: true, length: { maximum: 60 }
  validates :body,  presence: true, length: { maximum: 240 }
end


