require 'rails_helper'

RSpec.describe OrderItem, type: :model do
  before(:each) do
    OrderItem.destroy_all
    Order.destroy_all
    Product.destroy_all
    User.destroy_all
    Tenant.destroy_all
  end

  let(:tenant) { Tenant.create!(name: "Test Shop") }
  let(:user) { User.create!(email: "customer@test.com", password: "password", role: :customer, tenant: tenant) }

  describe "associations" do
    it "belongs to order" do
      association = OrderItem.reflect_on_association(:order)
      expect(association.macro).to eq(:belongs_to)
    end

    it "belongs to product" do
      association = OrderItem.reflect_on_association(:product)
      expect(association.macro).to eq(:belongs_to)
    end
  end

  describe "creation" do
    it "can be created with all required attributes" do
      ActsAsTenant.with_tenant(tenant) do
        product = Product.create!(name: "Test Product", price_cents: 1000, stock_quantity: 10)
        order = Order.create!(tenant: tenant, user: user, total_cents: 2000, status: "paid")
        
        order_item = OrderItem.create!(
          order: order,
          product: product,
          quantity: 2,
          price_cents: 1000
        )
        
        expect(order_item).to be_persisted
        expect(order_item.quantity).to eq(2)
        expect(order_item.price_cents).to eq(1000)
      end
    end

    it "captures price at time of order" do
      ActsAsTenant.with_tenant(tenant) do
        product = Product.create!(name: "Test Product", price_cents: 1000, stock_quantity: 10)
        order = Order.create!(tenant: tenant, user: user, total_cents: 1000, status: "paid")
        order_item = OrderItem.create!(order: order, product: product, quantity: 1, price_cents: 1000)
        
        # Change product price
        product.update!(price_cents: 2000)
        
        # Order item still has original price
        expect(order_item.reload.price_cents).to eq(1000)
        expect(product.reload.price_cents).to eq(2000)
      end
    end
  end
end
