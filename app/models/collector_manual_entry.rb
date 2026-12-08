class CollectorManualEntry < ApplicationRecord
  acts_as_tenant(:account)

  KINDS = %w[expense drawing capital].freeze

  before_validation { self.category = nil unless kind == "expense" }

  validates :kind, inclusion: { in: KINDS }
  validates :category, inclusion: { in: CollectorBooks::EXPENSE_CATEGORIES.keys }, if: -> { kind == "expense" }
  validates :amount, numericality: { greater_than: 0 }
  validates :entry_date, presence: true

  def as_row
    { id: id, kind: kind, category: category, amount: amount.to_f,
      date: entry_date.strftime("%d %b %Y"), description: description }
  end
end