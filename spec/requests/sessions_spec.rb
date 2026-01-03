require 'rails_helper'

RSpec.describe "Sessions", type: :request do
  before(:each) do
    PlatformLedger.destroy_all
    OrderItem.destroy_all
    Order.destroy_all
    Product.destroy_all
    User.destroy_all
    Tenant.destroy_all
  end

  describe "GET /login" do
    it "returns http success" do
      get "/login"
      expect(response).to have_http_status(:success)
    end
  end

  describe "POST /login" do
    it "logs in with valid credentials" do
      tenant = Tenant.create!(name: "Test Shop")
      user = User.create!(email: "login_test@example.com", password: "password", role: :shop_owner, tenant: tenant)
      
      post "/login", params: { email: "login_test@example.com", password: "password" }
      expect(response).to redirect_to(root_path)
    end

    it "fails with invalid credentials" do
      post "/login", params: { email: "wrong@example.com", password: "wrong" }
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "DELETE /logout" do
    it "logs out successfully" do
      delete "/logout"
      expect(response).to redirect_to(login_path)
    end
  end
end

