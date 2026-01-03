require 'rails_helper'

RSpec.describe Tenant, type: :model do
  before(:each) do
    User.destroy_all
    Tenant.destroy_all
  end

  describe "associations" do
    it "has many users" do
      association = Tenant.reflect_on_association(:users)
      expect(association.macro).to eq(:has_many)
    end

    it "has many products" do
      association = Tenant.reflect_on_association(:products)
      expect(association.macro).to eq(:has_many)
    end

    it "has many orders" do
      association = Tenant.reflect_on_association(:orders)
      expect(association.macro).to eq(:has_many)
    end
  end

  describe "creation" do
    it "can be created with a name" do
      tenant = Tenant.create!(name: "Test Shop")
      expect(tenant).to be_persisted
      expect(tenant.name).to eq("Test Shop")
    end

    it "can have multiple users" do
      tenant = Tenant.create!(name: "Unique Test Shop")
      user1 = User.create!(email: "user1@test.com", password: "password", role: :customer, tenant: tenant)
      user2 = User.create!(email: "user2@test.com", password: "password", role: :shop_owner, tenant: tenant)
      
      expect(tenant.users.count).to eq(2)
      expect(tenant.users).to include(user1, user2)
    end
  end

  describe "validations" do
    it "requires a unique name" do
      Tenant.create!(name: "Duplicate Test")
      duplicate = Tenant.new(name: "Duplicate Test")
      expect(duplicate.valid?).to be false
      expect(duplicate.errors[:name]).to include("has already been taken")
    end

    it "requires a name" do
      tenant = Tenant.new
      expect(tenant.valid?).to be false
      expect(tenant.errors[:name]).to include("can't be blank")
    end
  end
end
