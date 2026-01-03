class PlatformLedger < ApplicationRecord
  belongs_to :order
  belongs_to :tenant

  validates :gross_amount_cents, presence: true, numericality: { greater_than: 0 }
  validates :platform_fee_cents, presence: true, numericality: { greater_than_or_equal_to: 0 }

  scope :for_tenant, ->(tenant) { where(tenant: tenant) }
  scope :recent, -> { order(created_at: :desc) }

  def self.total_revenue
    sum(:gross_amount_cents)
  end

  def self.total_fees
    sum(:platform_fee_cents)
  end

  def gross_amount_in_dollars
    gross_amount_cents / 100.0
  end

  def platform_fee_in_dollars
    platform_fee_cents / 100.0
  end

  def fee_percentage
    return 0 if gross_amount_cents.zero?
    (platform_fee_cents.to_f / gross_amount_cents * 100).round(2)
  end
end
