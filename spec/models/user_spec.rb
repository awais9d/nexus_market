require 'rails_helper'

RSpec.describe User, type: :model do
  before(:each) do
    User.destroy_all
    Tenant.destroy_all
  end

  describe "validations" do
    it "requires an email" do
      user = User.new(password: "password", role: :customer)
      expect(user.valid?).to be false
      expect(user.errors[:email]).to include("can't be blank")
    end

    it "requires a unique email" do
      tenant = Tenant.create!(name: "Unique Shop For Email Test")
      User.create!(email: "test@example.com", password: "password", role: :customer, tenant: tenant)
      
      duplicate_user = User.new(email: "test@example.com", password: "password", role: :customer, tenant: tenant)
      expect(duplicate_user.valid?).to be false
      expect(duplicate_user.errors[:email]).to include("has already been taken")
    end

    it "requires a password" do
      user = User.new(email: "test@example.com", role: :customer)
      expect(user.valid?).to be false
    end
  end

  describe "associations" do
    it "belongs to tenant (optional)" do
      association = User.reflect_on_association(:tenant)
      expect(association.macro).to eq(:belongs_to)
      expect(association.options[:optional]).to be true
    end
  end

  describe "roles" do
    it "defines super_admin role" do
      user = User.new(email: "admin@test.com", password: "password", role: :super_admin)
      expect(user.super_admin?).to be true
      expect(user.shop_owner?).to be false
      expect(user.customer?).to be false
    end

    it "defines shop_owner role" do
      user = User.new(email: "owner@test.com", password: "password", role: :shop_owner)
      expect(user.shop_owner?).to be true
      expect(user.super_admin?).to be false
      expect(user.customer?).to be false
    end

    it "defines customer role" do
      user = User.new(email: "customer@test.com", password: "password", role: :customer)
      expect(user.customer?).to be true
      expect(user.super_admin?).to be false
      expect(user.shop_owner?).to be false
    end
  end

  describe "password encryption" do
    it "encrypts password using has_secure_password" do
      user = User.new(email: "test@example.com", password: "mypassword", role: :customer)
      user.save
      expect(user.password_digest).not_to be_nil
      expect(user.password_digest).not_to eq("mypassword")
      expect(user.password_digest).to start_with("$2a$") # BCrypt hash format
    end

    it "authenticates with correct password" do
      tenant = Tenant.create!(name: "Unique Shop For Auth Test")
      user = User.create!(email: "auth_test@example.com", password: "correct", role: :customer, tenant: tenant)
      expect(user.authenticate("correct")).to eq(user)
      expect(user.authenticate("wrong")).to be false
    end
  end
end
