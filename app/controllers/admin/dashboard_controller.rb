class Admin::DashboardController < ApplicationController
  before_action :require_super_admin!

  def index
    ActsAsTenant.without_tenant do
      @total_revenue = PlatformLedger.sum(:gross_amount_cents)
      @total_platform_fees = PlatformLedger.sum(:platform_fee_cents)
      @total_orders = Order.count
      @total_tenants = Tenant.count
      @recent_orders = Order.includes(:tenant).order(created_at: :desc).limit(10)
      @revenue_by_tenant = PlatformLedger.joins(:tenant)
                                         .group('tenants.name')
                                         .sum(:gross_amount_cents)
    end
  end

  private

  def require_super_admin!
    unless current_user&.super_admin?
      redirect_to root_path, alert: 'Access denied. Super admins only.'
    end
  end
end

