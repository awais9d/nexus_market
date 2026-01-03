class Order < ApplicationRecord
  belongs_to :tenant
  belongs_to :user
  has_many :order_items, dependent: :destroy
  has_one :platform_ledger, dependent: :destroy

  acts_as_tenant(:tenant)

  validates :total_cents, presence: true, numericality: { greater_than: 0 }
  validates :status, presence: true, inclusion: { in: %w[pending paid cancelled] }

  scope :paid, -> { where(status: 'paid') }
  scope :recent, -> { order(created_at: :desc) }

  def total_in_dollars
    total_cents / 100.0
  end
end
