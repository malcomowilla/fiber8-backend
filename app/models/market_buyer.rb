class MarketBuyer < ApplicationRecord
  has_secure_password
  has_many :market_listings, dependent: :destroy
  has_many :market_payments, dependent: :destroy

  TYPES = %w[recycler organic equipment transport ngo other].freeze

  validates :company_name, :email, :phone_number, presence: true
  validates :email, uniqueness: { case_sensitive: false }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, if: -> { password.present? }
  validates :buyer_type, inclusion: { in: TYPES }
  validates :status, inclusion: { in: %w[pending verified suspended] }

  before_validation { self.email = email.to_s.strip.downcase }

  def verified? = status == 'verified'
  def free_trial_used? = free_trial_used_at.present?
end