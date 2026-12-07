class CollectorCustomer < ApplicationRecord
  acts_as_tenant(:account, require_tenant: true)

  belongs_to :collector_building
  has_many :collector_transactions, dependent: :nullify
  has_many :collector_invoices, dependent: :nullify
  has_many :collector_bag_movements, dependent: :nullify

  validates :name, :unit, presence: true
  validates :monthly_fee, numericality: { greater_than: 0 }, allow_nil: true
  validate :building_is_in_my_account

  after_create :assign_account_code

  # flat monthly charge: this customer's own fee if set, otherwise the platform default (KSh 200)
  def fee
    monthly_fee || CollectorTransaction::MONTHLY_FEE
  end

  def as_row
    {
      id: id, name: name, phone: phone, buildingId: collector_building_id, unit: unit,
      credit: credit.to_f, accountCode: account_code,
      fee: fee.to_f, customFee: monthly_fee.present?
    }
  end

  private

  # the tenant scope means this only finds buildings of the current account
  def building_is_in_my_account
    errors.add(:collector_building_id, "is invalid") unless CollectorBuilding.exists?(collector_building_id)
  end

  # TK1001, TK1002 ... one number series for the whole platform because everyone pays the same paybill
  def assign_account_code
    update_column(:account_code, "TK#{1000 + id}")
  end
end