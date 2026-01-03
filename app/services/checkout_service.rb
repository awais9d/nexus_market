class CheckoutService
  class OutOfStock < StandardError; end
  class ProductNotFound < StandardError; end

  def initialize(tenant:, product_id:, quantity:, user:)
    @tenant = tenant
    @product_id = product_id
    @quantity = quantity
    @user = user
  end

  def call
    validate_inputs!

    ActiveRecord::Base.transaction do
      # CONCURRENCY PROTECTION
      # Using .lock.find (not find_by) is intentional here for pessimistic locking
      # This locks the product row at DB level with SELECT ... FOR UPDATE
      product = Product.lock.find(@product_id)

      validate_stock!(product)

      product.update!(stock_quantity: product.stock_quantity - @quantity)

      order = create_order(product)

      create_order_item(order, product)

      create_platform_ledger(order)

      order
    end
  rescue ActiveRecord::RecordNotFound
    raise ProductNotFound, "Product with ID #{@product_id} not found"
  end

  private

  def validate_inputs!
    raise ArgumentError, "Quantity must be positive" unless @quantity.positive?
    raise ArgumentError, "User is required" unless @user
    raise ArgumentError, "Tenant is required" unless @tenant
  end

  def validate_stock!(product)
    raise OutOfStock, "Insufficient stock. Available: #{product.stock_quantity}" if product.stock_quantity < @quantity
  end

  def create_order(product)
    Order.create!(
      tenant: @tenant,
      user: @user,
      total_cents: product.price_cents * @quantity,
      status: "paid"
    )
  end

  def create_order_item(order, product)
    OrderItem.create!(
      order: order,
      product: product,
      quantity: @quantity,
      price_cents: product.price_cents
    )
  end

  def create_platform_ledger(order)
    # Platform fee is 5% of gross amount
    PlatformLedger.create!(
      order: order,
      tenant: @tenant,
      gross_amount_cents: order.total_cents,
      platform_fee_cents: calculate_platform_fee(order.total_cents)
    )
  end

  def calculate_platform_fee(amount_cents)
    (amount_cents * 0.05).to_i
  end
end
