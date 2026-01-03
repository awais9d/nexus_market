class ApplicationController < ActionController::Base
  set_current_tenant_through_filter

  before_action :authenticate_user!
  before_action :set_current_tenant

  helper_method :current_user

  private

  def authenticate_user!
    redirect_to login_path unless current_user
  end

  def current_user
    @current_user ||= User.find_by(id: session[:user_id])
  end

  def set_current_tenant
    return if current_user&.super_admin?

    # MULTI-TENANCY GUARANTEE:
    # Every request is scoped to the user's tenant
    ActsAsTenant.current_tenant = current_user&.tenant
  end
end
