class OrderItem < ApplicationRecord
  belongs_to :order
  belongs_to :product

  validates :quantity, presence: true, numericality: { greater_than: 0 }
  validates :price_cents, presence: true, numericality: { greater_than: 0 }

  def subtotal_cents
    price_cents * quantity
  end

  def subtotal_in_dollars
    subtotal_cents / 100.0
  end

  def price_in_dollars
    price_cents / 100.0
  end
end
