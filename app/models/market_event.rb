class MarketEvent < ApplicationRecord
  belongs_to :market_listing
  KINDS = %w[view call whatsapp report].freeze
  validates :kind, inclusion: { in: KINDS }
end


