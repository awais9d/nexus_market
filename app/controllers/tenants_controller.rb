class TenantsController < ApplicationController
  before_action :require_super_admin!
  before_action :set_tenant, only: [:show]

  def index
    @tenants = Tenant.all
  end

  def new
    @tenant = Tenant.new
  end

  def create
    @tenant = Tenant.new(tenant_params)

    if @tenant.save
      redirect_to tenants_path, notice: 'Tenant was successfully created.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    # Load tenant data without tenant scope
    ActsAsTenant.without_tenant do
      @products = @tenant.products
      @orders = @tenant.orders
    end
  end

  private

  def set_tenant
    @tenant = Tenant.find_by!(id: params[:id])
  rescue ActiveRecord::RecordNotFound
    redirect_to tenants_path, alert: 'Tenant not found.'
  end

  def tenant_params
    params.require(:tenant).permit(:name)
  end

  def require_super_admin!
    unless current_user&.super_admin?
      redirect_to root_path, alert: 'Access denied. Super admins only.'
    end
  end
end

