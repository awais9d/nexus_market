class Product < ApplicationRecord
  belongs_to :tenant

  acts_as_tenant(:tenant)

  validates :name, presence: true
  validates :price_cents, presence: true, numericality: { greater_than: 0 }
  validates :stock_quantity, presence: true, numericality: { greater_than_or_equal_to: 0 }

  scope :in_stock, -> { where('stock_quantity > 0') }
  scope :out_of_stock, -> { where(stock_quantity: 0) }

  def price_in_dollars
    price_cents / 100.0
  end

  def in_stock?
    stock_quantity > 0
  end
end
