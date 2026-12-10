class MarketPayment < ApplicationRecord
  belongs_to :market_listing
  belongs_to :market_buyer

  STATUSES = %w[pending completed failed cancelled].freeze
  validates :status, inclusion: { in: STATUSES }
  validates :amount, numericality: { greater_than: 0 }
  validates :billing, inclusion: { in: %w[daily monthly] }
end
