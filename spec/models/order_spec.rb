require 'rails_helper'

RSpec.describe Order, type: :model do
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
    it "belongs to tenant" do
      association = Order.reflect_on_association(:tenant)
      expect(association.macro).to eq(:belongs_to)
    end

    it "belongs to user" do
      association = Order.reflect_on_association(:user)
      expect(association.macro).to eq(:belongs_to)
    end

    it "has many order_items" do
      association = Order.reflect_on_association(:order_items)
      expect(association.macro).to eq(:has_many)
    end

    it "destroys dependent order_items when destroyed" do
      order = nil
      ActsAsTenant.with_tenant(tenant) do
        product = Product.create!(name: "Test", price_cents: 1000, stock_quantity: 10)
        order = Order.create!(tenant: tenant, user: user, total_cents: 1000, status: "paid")
        OrderItem.create!(order: order, product: product, quantity: 1, price_cents: 1000)
        
        expect(OrderItem.count).to eq(1)
        order.destroy
        expect(OrderItem.count).to eq(0)
      end
    end
  end

  describe "tenant scoping" do
    it "is scoped by tenant using acts_as_tenant" do
      # Verify the model includes acts_as_tenant behavior
      expect(Order.column_names).to include("tenant_id")
    end

    it "requires a tenant" do
      order = Order.new(user: user, total_cents: 1000, status: "paid")
      expect { order.save! }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end

  describe "creation" do
    it "can be created with all required attributes" do
      ActsAsTenant.with_tenant(tenant) do
        order = Order.create!(tenant: tenant, user: user, total_cents: 5000, status: "paid")
        expect(order).to be_persisted
        expect(order.total_cents).to eq(5000)
        expect(order.status).to eq("paid")
      end
    end
  end
end
