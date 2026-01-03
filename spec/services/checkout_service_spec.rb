require 'rails_helper'

RSpec.describe CheckoutService do
  before(:each) do
    # Clean database before each test - order matters due to foreign keys
    PlatformLedger.destroy_all
    OrderItem.destroy_all
    Order.destroy_all
    Product.destroy_all
    User.destroy_all
    Tenant.destroy_all
  end

  describe "preventing race conditions" do
    it "prevents overselling under concurrent requests" do
      tenant = Tenant.create!(name: "Shop A")
      user = User.create!(email: "customer1@example.com", password: "password", role: :customer, tenant: tenant)
      
      product = Product.create!(
        tenant: tenant,
        name: "Rare Item",
        price_cents: 1000,
        stock_quantity: 1
      )

      # Simulate two concurrent purchase attempts
      threads = 2.times.map do
        Thread.new do
          begin
            ActsAsTenant.with_tenant(tenant) do
              described_class.new(
                tenant: tenant,
                product_id: product.id,
                quantity: 1,
                user: user
              ).call
            end
          rescue CheckoutService::OutOfStock
            nil
          end
        end
      end

      threads.each(&:join)

      # Verify stock is not negative and only one order succeeded
      product.reload
      expect(product.stock_quantity).to eq(0)
      expect(Order.count).to eq(1)
      
      # Verify platform ledger entry was created
      expect(PlatformLedger.count).to eq(1)
      ledger = PlatformLedger.first
      expect(ledger.platform_fee_cents).to eq(50) # 5% of 1000
    end
  end

  describe "successful checkout" do
    it "creates order, order item, and platform ledger entry" do
      tenant = Tenant.create!(name: "Shop B")
      user = User.create!(email: "customer2@example.com", password: "password", role: :customer, tenant: tenant)
      
      product = Product.create!(
        tenant: tenant,
        name: "Test Product",
        price_cents: 2000,
        stock_quantity: 10
      )

      ActsAsTenant.with_tenant(tenant) do
        order = described_class.new(
          tenant: tenant,
          product_id: product.id,
          quantity: 2,
          user: user
        ).call

        expect(order).to be_persisted
        expect(order.total_cents).to eq(4000)
        expect(order.user).to eq(user)
        expect(order.order_items.count).to eq(1)
        
        order_item = order.order_items.first
        expect(order_item.quantity).to eq(2)
        expect(order_item.price_cents).to eq(2000)
        
        product.reload
        expect(product.stock_quantity).to eq(8)
        
        ledger = PlatformLedger.last
        expect(ledger.gross_amount_cents).to eq(4000)
        expect(ledger.platform_fee_cents).to eq(200) # 5% of 4000
      end
    end
  end

  describe "out of stock handling" do
    it "raises OutOfStock error when quantity exceeds stock" do
      tenant = Tenant.create!(name: "Shop C")
      user = User.create!(email: "customer3@example.com", password: "password", role: :customer, tenant: tenant)
      
      product = Product.create!(
        tenant: tenant,
        name: "Limited Item",
        price_cents: 1000,
        stock_quantity: 1
      )

      ActsAsTenant.with_tenant(tenant) do
        expect {
          described_class.new(
            tenant: tenant,
            product_id: product.id,
            quantity: 2,
            user: user
          ).call
        }.to raise_error(CheckoutService::OutOfStock)
      end

      # Verify no order was created and stock unchanged
      expect(Order.count).to eq(0)
      product.reload
      expect(product.stock_quantity).to eq(1)
    end
  end
end
