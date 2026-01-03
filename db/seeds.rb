puts "Seeding database..."

# Clean up existing data
PlatformLedger.destroy_all
OrderItem.destroy_all
Order.destroy_all
Product.destroy_all
User.destroy_all
Tenant.destroy_all

puts "Cleaned existing data"

# Create Super Admin
super_admin = User.create!(
  email: "admin@nexusmarket.com",
  password: "admin123",
  role: :super_admin
)
puts "Created Super Admin: #{super_admin.email} / admin123"

# Create Tenant 1: Electronics Shop
tenant1 = Tenant.create!(name: "TechWorld Electronics")
puts "Created Tenant: #{tenant1.name}"

shop_owner1 = User.create!(
  email: "owner@techworld.com",
  password: "owner123",
  role: :shop_owner,
  tenant: tenant1
)
puts "Shop Owner: #{shop_owner1.email} / owner123"

customer1 = User.create!(
  email: "customer1@example.com",
  password: "customer123",
  role: :customer,
  tenant: tenant1
)
puts "Customer: #{customer1.email} / customer123"

ActsAsTenant.with_tenant(tenant1) do
  Product.create!([
    { name: "iPhone 15 Pro", price_cents: 99900, stock_quantity: 50 },
    { name: "Samsung Galaxy S24", price_cents: 79900, stock_quantity: 30 },
    { name: "MacBook Air M2", price_cents: 119900, stock_quantity: 20 },
    { name: "AirPods Pro", price_cents: 24900, stock_quantity: 100 },
    { name: "iPad Air", price_cents: 59900, stock_quantity: 40 }
  ])
  puts "Created 5 products"
end

# Create Tenant 2: Fashion Store
tenant2 = Tenant.create!(name: "StyleHub Fashion")
puts "Created Tenant: #{tenant2.name}"

shop_owner2 = User.create!(
  email: "owner@stylehub.com",
  password: "owner123",
  role: :shop_owner,
  tenant: tenant2
)
puts "Shop Owner: #{shop_owner2.email} / owner123"

customer2 = User.create!(
  email: "customer2@example.com",
  password: "customer123",
  role: :customer,
  tenant: tenant2
)
puts "Customer: #{customer2.email} / customer123"

ActsAsTenant.with_tenant(tenant2) do
  Product.create!([
    { name: "Designer Jeans", price_cents: 8900, stock_quantity: 75 },
    { name: "Leather Jacket", price_cents: 24900, stock_quantity: 25 },
    { name: "Running Shoes", price_cents: 12900, stock_quantity: 60 },
    { name: "Cashmere Sweater", price_cents: 15900, stock_quantity: 40 },
    { name: "Sunglasses", price_cents: 19900, stock_quantity: 80 }
  ])
  puts "Created 5 products"
end

# Create Tenant 3: Book Store
tenant3 = Tenant.create!(name: "BookHaven")
puts "Created Tenant: #{tenant3.name}"

shop_owner3 = User.create!(
  email: "owner@bookhaven.com",
  password: "owner123",
  role: :shop_owner,
  tenant: tenant3
)
puts "Shop Owner: #{shop_owner3.email} / owner123"

customer3 = User.create!(
  email: "customer3@example.com",
  password: "customer123",
  role: :customer,
  tenant: tenant3
)
puts "Customer: #{customer3.email} / customer123"

ActsAsTenant.with_tenant(tenant3) do
  Product.create!([
    { name: "The Great Gatsby", price_cents: 1299, stock_quantity: 150 },
    { name: "1984 by Orwell", price_cents: 1499, stock_quantity: 120 },
    { name: "To Kill a Mockingbird", price_cents: 1399, stock_quantity: 100 },
    { name: "Harry Potter Box Set", price_cents: 8999, stock_quantity: 50 },
    { name: "Programming Ruby", price_cents: 4999, stock_quantity: 75 }
  ])
  puts "Created 5 products"
end

# Create some sample orders to demonstrate platform functionality
puts "\nCreating sample orders..."

ActsAsTenant.with_tenant(tenant1) do
  product = Product.first
  order = CheckoutService.new(
    tenant: tenant1,
    product_id: product.id,
    quantity: 2,
    user: customer1
  ).call
  puts "Created order ##{order.id} for #{tenant1.name}"
end

ActsAsTenant.with_tenant(tenant2) do
  product = Product.first
  order = CheckoutService.new(
    tenant: tenant2,
    product_id: product.id,
    quantity: 1,
    user: customer2
  ).call
  puts "Created order ##{order.id} for #{tenant2.name}"
end

ActsAsTenant.with_tenant(tenant3) do
  product = Product.first
  order = CheckoutService.new(
    tenant: tenant3,
    product_id: product.id,
    quantity: 3,
    user: customer3
  ).call
  puts "Created order ##{order.id} for #{tenant3.name}"
end

puts "\n" + "="*50
puts "Seeding completed successfully!"
puts "="*50
puts "\nLOGIN CREDENTIALS:"
puts "\nSuper Admin:"
puts "  Email: admin@nexusmarket.com"
puts "  Password: admin123"
puts "\nShop Owners:"
puts "  Email: owner@techworld.com / Password: owner123"
puts "  Email: owner@stylehub.com / Password: owner123"
puts "  Email: owner@bookhaven.com / Password: owner123"
puts "\nCustomers:"
puts "  Email: customer1@example.com / Password: customer123 (TechWorld)"
puts "  Email: customer2@example.com / Password: customer123 (StyleHub)"
puts "  Email: customer3@example.com / Password: customer123 (BookHaven)"
puts "="*50
