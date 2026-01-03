# Testing Guide for NexusMarket

This document provides step-by-step instructions to manually test all features of the NexusMarket platform.

## Prerequisites

1. Ensure the server is running:
```bash
rails server
```

2. Database is seeded:
```bash
rails db:seed
```

3. Navigate to: `http://localhost:3000`

---

## Test Scenarios

### 1. Super Admin Features

#### Login as Super Admin
1. Go to `http://localhost:3000/login`
2. Enter credentials:
   - Email: `admin@nexusmarket.com`
   - Password: `admin123`
3. Click "Login"
4. ✅ **Expected**: Redirected to Admin Dashboard

#### View Global Dashboard
1. Verify you see:
   - Total Revenue across all shops
   - Total Platform Fees (5% of revenue)
   - Total Orders count
   - Total Tenants count
   - Revenue breakdown by tenant
   - Recent orders from all tenants
2. ✅ **Expected**: All metrics display correctly

#### Create a New Tenant
1. Click "Tenants" in the navigation
2. Click "New Tenant"
3. Enter: "Test Shop 123"
4. Click "Create Tenant"
5. ✅ **Expected**: Tenant created, redirected to tenant list

#### View Tenant Details
1. From tenant list, click "View" on any tenant
2. ✅ **Expected**: See tenant's products and orders

#### Logout
1. Click "Logout" button
2. ✅ **Expected**: Redirected to login page

---

### 2. Shop Owner Features

#### Login as Shop Owner
1. Go to `http://localhost:3000/login`
2. Enter credentials (choose one):
   - Email: `owner@techworld.com`
   - Password: `owner123`
3. Click "Login"
4. ✅ **Expected**: Redirected to Products page

#### View Products (Own Tenant Only)
1. Verify you see only products for your tenant
2. Note the tenant name in navigation bar
3. ✅ **Expected**: Only TechWorld Electronics products visible

#### Create a New Product
1. Click "New Product"
2. Fill in:
   - Name: "Test Product"
   - Price (cents): 5000 (= $50.00)
   - Stock Quantity: 25
3. Click "Create Product"
4. ✅ **Expected**: Product created and appears in list

#### Edit a Product
1. Click "Edit" on any product
2. Change stock quantity to 100
3. Click "Update Product"
4. ✅ **Expected**: Product updated with new stock

#### Delete a Product
1. Click "Delete" on a product
2. Confirm the deletion
3. ✅ **Expected**: Product removed from list

#### View Orders (Own Tenant Only)
1. Click "Orders" in navigation
2. ✅ **Expected**: See only orders for your tenant
3. Verify you cannot see orders from other shops

#### View Order Details
1. Click "View" on any order
2. ✅ **Expected**: See order details with order items

#### Verify No Access to Admin Features
1. Try to access: `http://localhost:3000/admin/dashboard`
2. ✅ **Expected**: Redirected with "Access denied" message
3. Try to access: `http://localhost:3000/tenants`
4. ✅ **Expected**: Redirected with "Access denied" message

---

### 3. Customer Features

#### Login as Customer
1. Logout if logged in
2. Go to `http://localhost:3000/login`
3. Enter credentials:
   - Email: `customer1@example.com`
   - Password: `customer123`
4. Click "Login"
5. ✅ **Expected**: Redirected to Products (browse mode)

#### Browse Products
1. View products for your tenant (TechWorld Electronics)
2. Note that products from other tenants are NOT visible
3. ✅ **Expected**: Only products from your tenant's shop

#### View Product Details
1. Click "View Details" on any product with stock
2. ✅ **Expected**: See product details with "Place Order" form

#### Place an Order (Normal Stock)
1. On product detail page
2. Enter quantity: 1
3. Click "Place Order"
4. ✅ **Expected**: Redirected to order confirmation
5. ✅ **Expected**: See order details with correct total

#### Verify Stock Decreased
1. Navigate back to the product
2. ✅ **Expected**: Stock quantity decreased by 1

#### View My Orders
1. Click "My Orders" in navigation
2. ✅ **Expected**: See all your orders (no one else's)

#### Test Out of Stock
1. Find a product with low stock (or create one as shop owner)
2. Try to order more than available
3. ✅ **Expected**: "Product out of stock!" error message
4. ✅ **Expected**: No order created, stock unchanged

#### Verify Cannot Edit Products
1. Try to access: `http://localhost:3000/products/new`
2. ✅ **Expected**: Redirected with "Access denied" message

---

### 4. Data Isolation Testing

#### Test Cross-Tenant Isolation
1. Login as customer from TechWorld (customer1@example.com)
2. Note the products available
3. Logout
4. Login as customer from StyleHub (customer2@example.com)
5. ✅ **Expected**: Different products shown
6. ✅ **Expected**: Cannot see TechWorld's products

#### Test Order Isolation
1. Login as customer1@example.com (TechWorld)
2. Place an order
3. Note the order ID
4. Logout
5. Login as customer2@example.com (StyleHub)
6. Go to My Orders
7. ✅ **Expected**: Cannot see TechWorld customer's order

---

### 5. Concurrency Testing (Manual Simulation)

#### Test Race Condition Protection
1. As shop owner, create a product with stock = 1
2. Note the product ID
3. Open two browser windows (or use incognito)
4. Login as two different customers in each window
5. Navigate both to the product detail page
6. Click "Place Order" in both windows **as quickly as possible**
7. ✅ **Expected**: Only ONE order succeeds
8. ✅ **Expected**: Other customer sees "out of stock" error
9. ✅ **Expected**: Stock = 0 (not negative!)

---

### 6. Platform Commission Verification

#### Verify Commission Calculation
1. Login as super admin
2. Note current platform fees on dashboard
3. Logout and login as customer
4. Place an order for $100.00 (10,000 cents)
5. Logout and login as super admin again
6. ✅ **Expected**: Platform fees increased by $5.00 (500 cents)
7. ✅ **Expected**: 5% commission correctly calculated

#### Verify Cross-Tenant Reporting
1. As super admin, view dashboard
2. Check "Revenue by Tenant" table
3. ✅ **Expected**: See revenue from multiple tenants
4. Place order as customer from different tenant
5. Refresh admin dashboard
6. ✅ **Expected**: Both tenants' revenue displayed

---

### 7. Security Testing

#### Test Unauthorized Access
```
Try these URLs while NOT logged in:
- http://localhost:3000/products
  ✅ Expected: Redirected to login

- http://localhost:3000/admin/dashboard
  ✅ Expected: Redirected to login

- http://localhost:3000/orders
  ✅ Expected: Redirected to login
```

#### Test Role-Based Access
```
Login as Customer, then try:
- http://localhost:3000/admin/dashboard
  ✅ Expected: Access denied

- http://localhost:3000/products/new
  ✅ Expected: Access denied

Login as Shop Owner, then try:
- http://localhost:3000/admin/dashboard
  ✅ Expected: Access denied

- http://localhost:3000/tenants
  ✅ Expected: Access denied
```

#### Test SQL Injection Protection
1. In login form, enter:
   - Email: `' OR '1'='1`
   - Password: `anything`
2. Click "Login"
3. ✅ **Expected**: "Invalid email or password" (not logged in)

---

## Automated Tests

Run the full test suite:
```bash
bundle exec rspec
```

### Expected Results:
```
22 examples, 0 failures, 10 pending

Key tests covered:
✅ Checkout Service (race conditions, stock management, platform fees)
✅ Tenant Isolation (data leakage prevention)
✅ Authentication (login/logout flows)
✅ Authorization (role-based access control)
```

### Run Specific Tests:
```bash
# Test concurrency protection
bundle exec rspec spec/services/checkout_service_spec.rb

# Test tenant isolation
bundle exec rspec spec/models/tenant_isolation_spec.rb

# Test authentication
bundle exec rspec spec/requests/sessions_spec.rb
```

---

## Edge Cases to Test

### 1. Negative Stock Prevention
- Try to order quantity greater than stock
- ✅ Expected: Error, no order created

### 2. Zero Stock Products
- Find product with stock = 0
- ✅ Expected: "Out of Stock" button (disabled)

### 3. Empty States
- Login as new tenant with no products
- ✅ Expected: "No products available" message

### 4. Form Validations
- Try to create product with empty name
- ✅ Expected: Validation error

### 5. Price Display
- Check that all prices display correctly in dollars
- ✅ Expected: $99.99 format (converted from cents)

---

## Performance Testing

### Load Testing (Optional)
```bash
# Using Apache Bench (if installed)
ab -n 100 -c 10 http://localhost:3000/

# Expected: Server handles concurrent requests without errors
```

### Database Query Monitoring
```ruby
# In Rails console
ActiveRecord::Base.logger = Logger.new(STDOUT)

# Then perform actions and watch queries
# Verify tenant_id is included in WHERE clauses
```

---

## Troubleshooting

### Issue: "Tenant must exist" error
**Solution**: Ensure you're logged in with a user that has a tenant (not super admin)

### Issue: Can't see any products
**Solution**: 
1. Verify you're logged into correct tenant
2. Check tenant name in navigation bar
3. Ensure products exist for that tenant

### Issue: Orders not showing
**Solution**:
1. Verify orders were created successfully
2. Check you're viewing orders for correct tenant
3. Customers see only their orders, shop owners see all tenant orders

### Issue: Platform fees not calculating
**Solution**:
1. Check PlatformLedger records in Rails console
2. Verify orders were completed successfully
3. Ensure you're viewing as super admin

---

## Success Criteria

All features are working correctly if:

- ✅ Super admin can see all tenants' data
- ✅ Shop owners can only manage their own tenant's products
- ✅ Customers can only see and order from their tenant's shop
- ✅ Race condition test shows only 1 order succeeds for last item
- ✅ Platform collects 5% on all orders
- ✅ All unauthorized access attempts are blocked
- ✅ All automated tests pass
- ✅ No tenant can see another tenant's data

---

## Test Data Reference

### Tenants
1. TechWorld Electronics
2. StyleHub Fashion
3. BookHaven

### Users by Role

**Super Admin:**
- admin@nexusmarket.com / admin123

**Shop Owners:**
- owner@techworld.com / owner123 (TechWorld)
- owner@stylehub.com / owner123 (StyleHub)
- owner@bookhaven.com / owner123 (BookHaven)

**Customers:**
- customer1@example.com / customer123 (TechWorld)
- customer2@example.com / customer123 (StyleHub)
- customer3@example.com / customer123 (BookHaven)

---

**Happy Testing! 🧪**

