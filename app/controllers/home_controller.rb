class HomeController < ApplicationController
  skip_before_action :authenticate_user!, only: [:index]

  def index
    if current_user
      if current_user.super_admin?
        redirect_to admin_dashboard_path
      elsif current_user.shop_owner?
        redirect_to products_path
      elsif current_user.customer?
        redirect_to products_path
      end
    end
  end
end

