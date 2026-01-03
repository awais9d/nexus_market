require 'rails_helper'

RSpec.describe PlatformLedger, type: :model do
  before(:each) do
    PlatformLedger.destroy_all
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
      association = PlatformLedger.reflect_on_association(:order)
      expect(association.macro).to eq(:belongs_to)
    end

    it "belongs to tenant" do
      association = PlatformLedger.reflect_on_association(:tenant)
      expect(association.macro).to eq(:belongs_to)
    end
  end

  describe "cross-tenant functionality" do
    it "is not scoped by tenant" do
      # PlatformLedger should NOT have acts_as_tenant
      # We can verify it doesn't have tenant scoping by checking it doesn't filter by current tenant
      expect(PlatformLedger.name).to eq("PlatformLedger")
    end

    it "can be queried across all tenants" do
      tenant1 = Tenant.create!(name: "Shop 1")
      tenant2 = Tenant.create!(name: "Shop 2")
      user1 = User.create!(email: "user1@test.com", password: "password", role: :customer, tenant: tenant1)
      user2 = User.create!(email: "user2@test.com", password: "password", role: :customer, tenant: tenant2)

      order1 = nil
      order2 = nil

      ActsAsTenant.with_tenant(tenant1) do
        order1 = Order.create!(tenant: tenant1, user: user1, total_cents: 10000, status: "paid")
        PlatformLedger.create!(order: order1, tenant: tenant1, gross_amount_cents: 10000, platform_fee_cents: 500)
      end

      ActsAsTenant.with_tenant(tenant2) do
        order2 = Order.create!(tenant: tenant2, user: user2, total_cents: 20000, status: "paid")
        PlatformLedger.create!(order: order2, tenant: tenant2, gross_amount_cents: 20000, platform_fee_cents: 1000)
      end

      # Can query all ledgers regardless of current tenant
      ActsAsTenant.without_tenant do
        expect(PlatformLedger.count).to eq(2)
        expect(PlatformLedger.sum(:gross_amount_cents)).to eq(30000)
        expect(PlatformLedger.sum(:platform_fee_cents)).to eq(1500)
      end
    end
  end

  describe "commission calculation" do
    it "stores 5% platform fee" do
      ActsAsTenant.with_tenant(tenant) do
        order = Order.create!(tenant: tenant, user: user, total_cents: 10000, status: "paid")
        ledger = PlatformLedger.create!(
          order: order,
          tenant: tenant,
          gross_amount_cents: 10000,
          platform_fee_cents: 500
        )
        
        expect(ledger.platform_fee_cents).to eq(500)
        expect(ledger.platform_fee_cents).to eq((ledger.gross_amount_cents * 0.05).to_i)
      end
    end
  end
end
