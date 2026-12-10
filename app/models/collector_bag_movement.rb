class CollectorBagMovement < ApplicationRecord
  acts_as_tenant :account
  belongs_to :collector_customer, optional: true
  belongs_to :collector_building, optional: true

  KINDS = %w[stock_in issued returned adjustment].freeze
  validates :kind, inclusion: { in: KINDS }
  validates :quantity, numericality: { only_integer: true, other_than: 0 }
  validates :quantity, numericality: { greater_than: 0 }, unless: -> { kind == "adjustment" }

  # signed effect on stock
  def effect = kind == "issued" ? -quantity : quantity

  def self.balance
    sum("CASE kind WHEN 'issued' THEN -quantity ELSE quantity END").to_i
  end

  def as_row
    { id: id, kind: kind, change: effect, note: note,
      customer: collector_customer&.name, building: collector_building&.name,
      at: created_at.in_time_zone(CollectorTransaction::ZONE).strftime("%d %b %Y %H:%M") }
  end
end


