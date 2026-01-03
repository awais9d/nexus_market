class OrdersController < ApplicationController
  before_action :set_order, only: [:show]

  def index
    @orders = if current_user.shop_owner?
                Order.includes(:order_items).all
              elsif current_user.customer?
                Order.where(user_id: current_user.id).includes(:order_items)
              else
                redirect_to(root_path, alert: 'Access denied.') and return
              end
  end

  def show
    if current_user.customer? && @order.user_id != current_user.id
      redirect_to root_path, alert: 'Access denied.'
    end
  end

  def create
    @order = CheckoutService.new(
      tenant: current_user.tenant,
      product_id: params[:product_id],
      quantity: params[:quantity].to_i,
      user: current_user
    ).call

    redirect_to order_path(@order), notice: 'Order placed successfully!'
  rescue CheckoutService::OutOfStock => e
    redirect_to product_path(params[:product_id]), alert: e.message
  rescue CheckoutService::ProductNotFound => e
    redirect_to products_path, alert: e.message
  rescue ArgumentError => e
    redirect_to products_path, alert: "Invalid order: #{e.message}"
  end

  private

  def set_order
    @order = Order.find_by!(id: params[:id])
  rescue ActiveRecord::RecordNotFound
    redirect_to orders_path, alert: 'Order not found.'
  end
end

