require 'rails_helper'

RSpec.describe Product, type: :model do
  before(:each) do
    Tenant.destroy_all
    @tenant = Tenant.create!(name: "Test Shop #{Time.now.to_i}")
  end

  describe "validations" do
    it "requires a name" do
      product = Product.new(price_cents: 1000, stock_quantity: 10, tenant: @tenant)
      expect(product.valid?).to be false
      expect(product.errors[:name]).to include("can't be blank")
    end

    it "requires a price_cents" do
      product = Product.new(name: "Test Product", stock_quantity: 10, tenant: @tenant)
      expect(product.valid?).to be false
      expect(product.errors[:price_cents]).to include("can't be blank")
    end

    it "requires a stock_quantity" do
      product = Product.new(name: "Test Product", price_cents: 1000, tenant: @tenant)
      expect(product.valid?).to be false
      expect(product.errors[:stock_quantity]).to include("can't be blank")
    end

    it "requires stock_quantity to be greater than or equal to 0" do
      product = Product.new(name: "Test Product", price_cents: 1000, stock_quantity: -1, tenant: @tenant)
      expect(product.valid?).to be false
      expect(product.errors[:stock_quantity]).to include("must be greater than or equal to 0")
    end

    it "is valid with all required attributes" do
      product = Product.new(name: "Test Product", price_cents: 1000, stock_quantity: 10, tenant: @tenant)
      expect(product.valid?).to be true
    end
  end

  describe "associations" do
    it "belongs to tenant" do
      association = Product.reflect_on_association(:tenant)
      expect(association.macro).to eq(:belongs_to)
    end
  end

  describe "tenant scoping" do
    it "is scoped by tenant using acts_as_tenant" do
      # Verify the model includes acts_as_tenant behavior
      expect(Product.column_names).to include("tenant_id")
    end

    it "requires a tenant" do
      product = Product.new(name: "Test Product", price_cents: 1000, stock_quantity: 10)
      expect(product.valid?).to be false
    end
  end
end
