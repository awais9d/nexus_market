require 'rails_helper'

RSpec.describe "Tenant Isolation", type: :model do
  before(:each) do
    PlatformLedger.destroy_all
    OrderItem.destroy_all
    Order.destroy_all
    Product.destroy_all
    User.destroy_all
    Tenant.destroy_all
  end

  describe "data isolation between tenants" do
    it "ensures Shop A cannot see Shop B's products" do
      tenant_a = Tenant.create!(name: "Shop A")
      tenant_b = Tenant.create!(name: "Shop B")

      # Create products for each tenant
      ActsAsTenant.with_tenant(tenant_a) do
        Product.create!(name: "Product A", price_cents: 1000, stock_quantity: 10)
      end

      ActsAsTenant.with_tenant(tenant_b) do
        Product.create!(name: "Product B", price_cents: 2000, stock_quantity: 20)
      end

      # Verify Shop A can only see its own products
      ActsAsTenant.with_tenant(tenant_a) do
        products = Product.all
        expect(products.count).to eq(1)
        expect(products.first.name).to eq("Product A")
      end

      # Verify Shop B can only see its own products
      ActsAsTenant.with_tenant(tenant_b) do
        products = Product.all
        expect(products.count).to eq(1)
        expect(products.first.name).to eq("Product B")
      end
    end

    it "ensures Shop A cannot see Shop B's orders" do
      tenant_a = Tenant.create!(name: "Shop A")
      tenant_b = Tenant.create!(name: "Shop B")
      
      user_a = User.create!(email: "user_a@example.com", password: "password", role: :customer, tenant: tenant_a)
      user_b = User.create!(email: "user_b@example.com", password: "password", role: :customer, tenant: tenant_b)

      product_a = nil
      product_b = nil

      ActsAsTenant.with_tenant(tenant_a) do
        product_a = Product.create!(name: "Product A", price_cents: 1000, stock_quantity: 10)
      end

      ActsAsTenant.with_tenant(tenant_b) do
        product_b = Product.create!(name: "Product B", price_cents: 2000, stock_quantity: 20)
      end

      # Create orders for each tenant
      ActsAsTenant.with_tenant(tenant_a) do
        CheckoutService.new(
          tenant: tenant_a,
          product_id: product_a.id,
          quantity: 1,
          user: user_a
        ).call
      end

      ActsAsTenant.with_tenant(tenant_b) do
        CheckoutService.new(
          tenant: tenant_b,
          product_id: product_b.id,
          quantity: 1,
          user: user_b
        ).call
      end

      # Verify Shop A can only see its own orders
      ActsAsTenant.with_tenant(tenant_a) do
        orders = Order.all
        expect(orders.count).to eq(1)
        expect(orders.first.tenant).to eq(tenant_a)
      end

      # Verify Shop B can only see its own orders
      ActsAsTenant.with_tenant(tenant_b) do
        orders = Order.all
        expect(orders.count).to eq(1)
        expect(orders.first.tenant).to eq(tenant_b)
      end
    end

    it "prevents creating products without a tenant context" do
      expect {
        Product.create!(name: "Orphan Product", price_cents: 1000, stock_quantity: 10)
      }.to raise_error(ActiveRecord::RecordInvalid, /Tenant must exist/)
    end

    it "allows super admin to see all tenants' data" do
      tenant_a = Tenant.create!(name: "Shop A")
      tenant_b = Tenant.create!(name: "Shop B")

      ActsAsTenant.with_tenant(tenant_a) do
        Product.create!(name: "Product A", price_cents: 1000, stock_quantity: 10)
      end

      ActsAsTenant.with_tenant(tenant_b) do
        Product.create!(name: "Product B", price_cents: 2000, stock_quantity: 20)
      end

      # Super admin can bypass tenant scope
      ActsAsTenant.without_tenant do
        products = Product.all
        expect(products.count).to eq(2)
        expect(products.map(&:name)).to match_array(["Product A", "Product B"])
      end
    end

    it "ensures platform ledger tracks all tenants correctly" do
      tenant_a = Tenant.create!(name: "Shop A")
      tenant_b = Tenant.create!(name: "Shop B")
      
      user_a = User.create!(email: "user_a@example.com", password: "password", role: :customer, tenant: tenant_a)
      user_b = User.create!(email: "user_b@example.com", password: "password", role: :customer, tenant: tenant_b)

      product_a = nil
      product_b = nil

      ActsAsTenant.with_tenant(tenant_a) do
        product_a = Product.create!(name: "Product A", price_cents: 10000, stock_quantity: 10)
      end

      ActsAsTenant.with_tenant(tenant_b) do
        product_b = Product.create!(name: "Product B", price_cents: 20000, stock_quantity: 20)
      end

      # Create orders
      ActsAsTenant.with_tenant(tenant_a) do
        CheckoutService.new(tenant: tenant_a, product_id: product_a.id, quantity: 1, user: user_a).call
      end

      ActsAsTenant.with_tenant(tenant_b) do
        CheckoutService.new(tenant: tenant_b, product_id: product_b.id, quantity: 1, user: user_b).call
      end

      # Platform ledger should track both tenants
      ActsAsTenant.without_tenant do
        ledgers = PlatformLedger.all
        expect(ledgers.count).to eq(2)
        
        total_revenue = PlatformLedger.sum(:gross_amount_cents)
        expect(total_revenue).to eq(30000) # 10000 + 20000
        
        total_fees = PlatformLedger.sum(:platform_fee_cents)
        expect(total_fees).to eq(1500) # 5% of 30000
      end
    end
  end
end

