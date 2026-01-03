# NexusMarket - Multi-Tenant SaaS E-Commerce Platform

A robust, production-ready multi-tenant SaaS platform built with Ruby on Rails, demonstrating advanced concepts in multi-tenancy, concurrency control, and secure data isolation.

## 🎯 Project Overview

NexusMarket is a backend platform that enables multiple independent shops (tenants) to operate their own e-commerce stores while the platform administrator tracks global revenue and collects platform fees on all transactions.

### Key Features

- **Multi-Tenant Architecture**: Row-level multitenancy with strict data isolation
- **Concurrency Protection**: Pessimistic locking to prevent race conditions
- **Platform Revenue Tracking**: Automatic 5% commission on all orders
- **Role-Based Access Control**: Super Admin, Shop Owner, and Customer roles
- **Secure Authentication**: Password-based authentication with bcrypt

## 🏗️ Architecture & Technical Decisions

### 1. Multi-Tenancy Strategy (Row-Level Isolation)

**Implementation**: We use the `acts_as_tenant` gem to implement row-level multitenancy where all data resides in a single database but is scoped by `tenant_id`.

**Key Components**:

```ruby
# app/controllers/application_controller.rb
class ApplicationController < ActionController::Base
  set_current_tenant_through_filter
  
  before_action :set_current_tenant
  
  def set_current_tenant
    return if current_user&.super_admin?
    ActsAsTenant.current_tenant = current_user&.tenant
  end
end
```

**Data Isolation Guarantees**:
- Every model scoped by tenant uses `acts_as_tenant(:tenant)`
- All queries automatically include `WHERE tenant_id = ?`
- Super admins can bypass tenant scope using `ActsAsTenant.without_tenant`
- Foreign key constraints ensure data integrity at the database level

**Why This Approach?**:
- ✅ Cost-effective: Single database for all tenants
- ✅ Easy to maintain: No need to manage multiple databases
- ✅ Simple backups: One database to backup
- ✅ Flexible: Easy to add new tenants dynamically

### 2. Concurrency & Locking Strategy

**Problem**: Two customers attempt to purchase the last item in stock simultaneously. Without proper locking, both transactions could succeed, resulting in negative stock.

**Solution**: Pessimistic Locking with Row-Level Database Locks

```ruby
# app/services/checkout_service.rb
def call
  ActiveRecord::Base.transaction do
    # PESSIMISTIC LOCKING: Lock the product row for this transaction
    product = Product.lock.find(@product_id)
    
    raise OutOfStock if product.stock_quantity < @quantity
    
    product.update!(stock_quantity: product.stock_quantity - @quantity)
    # ... rest of checkout logic
  end
end
```

**How It Works**:
1. `Product.lock` issues a `SELECT ... FOR UPDATE` SQL statement
2. The database places a row-level lock on the product record
3. Any concurrent transaction trying to access the same product will wait
4. Only one transaction can proceed at a time
5. The lock is released when the transaction completes

**Alternative Considered**: Optimistic Locking
- We added `lock_version` column to products table for future use
- Pessimistic locking chosen for guaranteed consistency
- Optimistic locking better for low-contention scenarios

**Race Condition Test**:
```ruby
# spec/services/checkout_service_spec.rb
it "prevents overselling under concurrent requests" do
  # Create product with stock of 1
  # Launch 2 threads attempting to purchase simultaneously
  # Verify: only 1 order succeeds, stock = 0 (not negative)
end
```

### 3. Cross-Tenant Platform Commission

**Challenge**: Track platform-wide revenue while maintaining tenant isolation.

**Solution**: Separate `platform_ledgers` table that exists outside tenant scope.

```ruby
# app/models/platform_ledger.rb
class PlatformLedger < ApplicationRecord
  belongs_to :order
  belongs_to :tenant
  # Note: No acts_as_tenant - this is cross-tenant by design
end
```

**Implementation**:
```ruby
# During checkout, create a ledger entry
PlatformLedger.create!(
  order: order,
  tenant: @tenant,
  gross_amount_cents: order.total_cents,
  platform_fee_cents: (order.total_cents * 0.05).to_i  # 5% commission
)
```

**Admin Dashboard Access**:
```ruby
# app/controllers/admin/dashboard_controller.rb
def index
  ActsAsTenant.without_tenant do  # Bypass tenant scope
    @total_revenue = PlatformLedger.sum(:gross_amount_cents)
    @total_platform_fees = PlatformLedger.sum(:platform_fee_cents)
    @revenue_by_tenant = PlatformLedger.joins(:tenant)
                                       .group('tenants.name')
                                       .sum(:gross_amount_cents)
  end
end
```

### 4. Security Measures

**Data Leakage Prevention**:
- Tenant scope enforced at controller level (before_action)
- Super admin explicitly bypasses scope only when needed
- Foreign key constraints prevent orphaned records
- Authorization checks in all controllers

**Authentication**:
- BCrypt password hashing via `has_secure_password`
- Session-based authentication
- Role-based access control (RBAC)

**Authorization Matrix**:
| Role | Products | Orders | Tenants | Dashboard |
|------|----------|--------|---------|-----------|
| Super Admin | View All | View All | CRUD | ✓ |
| Shop Owner | CRUD (own) | View (own) | - | - |
| Customer | View (own tenant) | View/Create (own) | - | - |

## 🚀 Setup Instructions

### Prerequisites

- Ruby 3.1.2 or higher
- PostgreSQL 12 or higher
- Rails 7.0.10
- Bundler

### Installation Steps

1. **Clone the repository**:
```bash
git clone <repository-url>
cd nexus_market
```

2. **Install dependencies**:
```bash
bundle install
```

3. **Configure database**:
```bash
# Update config/database.yml with your PostgreSQL credentials
cp config/database.yml.example config/database.yml
```

4. **Create and setup database**:
```bash
rails db:create
rails db:migrate
rails db:seed
```

5. **Start the server**:
```bash
rails server
```

6. **Access the application**:
- Navigate to: `http://localhost:3000`

## 👥 Default Login Credentials

After running `rails db:seed`, you can log in with:

### Super Admin
- **Email**: admin@nexusmarket.com
- **Password**: admin123
- **Access**: Global dashboard, tenant management, cross-tenant reports

### Shop Owners
| Email | Password | Tenant |
|-------|----------|--------|
| owner@techworld.com | owner123 | TechWorld Electronics |
| owner@stylehub.com | owner123 | StyleHub Fashion |
| owner@bookhaven.com | owner123 | BookHaven |

### Customers
| Email | Password | Tenant |
|-------|----------|--------|
| customer1@example.com | customer123 | TechWorld Electronics |
| customer2@example.com | customer123 | StyleHub Fashion |
| customer3@example.com | customer123 | BookHaven |

## 🧪 Running Tests

### Run all tests:
```bash
bundle exec rspec
```

### Run specific test suites:
```bash
# Test concurrency protection
bundle exec rspec spec/services/checkout_service_spec.rb

# Test authentication
bundle exec rspec spec/requests/sessions_spec.rb

# Test models
bundle exec rspec spec/models/
```

### Test Coverage Highlights

1. **Concurrency Test**: Simulates race condition with 2 threads attempting to purchase the last item
2. **Checkout Service**: Tests successful checkout, out of stock handling, platform fee calculation
3. **Authentication**: Tests login/logout flows with valid and invalid credentials
4. **Data Isolation**: Ensures tenants cannot access each other's data

## 📊 Database Schema

### Core Tables

**tenants**
- `id`: Primary key
- `name`: Shop name
- Relationships: has_many products, orders, users

**users**
- `id`: Primary key
- `email`: Unique email address
- `password_digest`: Encrypted password
- `role`: Enum (super_admin, shop_owner, customer)
- `tenant_id`: Foreign key (nullable for super_admins)

**products**
- `id`: Primary key
- `tenant_id`: Foreign key (indexed)
- `name`: Product name
- `price_cents`: Price in cents (integer)
- `stock_quantity`: Available stock
- `lock_version`: For optimistic locking support

**orders**
- `id`: Primary key
- `tenant_id`: Foreign key (indexed)
- `user_id`: Foreign key
- `total_cents`: Order total in cents
- `status`: Order status

**order_items**
- `id`: Primary key
- `order_id`: Foreign key
- `product_id`: Foreign key
- `quantity`: Quantity ordered
- `price_cents`: Price per item at time of order

**platform_ledgers** (Cross-tenant)
- `id`: Primary key
- `order_id`: Foreign key
- `tenant_id`: Foreign key (for reporting)
- `gross_amount_cents`: Total order amount
- `platform_fee_cents`: 5% platform commission

## 🔍 Key Files & Structure

```
app/
├── controllers/
│   ├── application_controller.rb    # Tenant scoping
│   ├── admin/
│   │   └── dashboard_controller.rb  # Cross-tenant reporting
│   ├── products_controller.rb       # Product CRUD
│   ├── orders_controller.rb         # Order management
│   ├── tenants_controller.rb        # Tenant management
│   └── sessions_controller.rb       # Authentication
├── models/
│   ├── tenant.rb                    # Tenant model
│   ├── user.rb                      # User with roles
│   ├── product.rb                   # Scoped by tenant
│   ├── order.rb                     # Scoped by tenant
│   └── platform_ledger.rb           # Cross-tenant
├── services/
│   └── checkout_service.rb          # Business logic with locking
└── views/
    ├── admin/                       # Admin dashboard
    ├── products/                    # Product views
    ├── orders/                      # Order views
    ├── tenants/                     # Tenant management
    └── sessions/                    # Login/logout
```

## 🎨 UI Features

- **Responsive Design**: Bootstrap 5 for modern, mobile-friendly UI
- **Role-Based Navigation**: Dynamic menu based on user role
- **Flash Messages**: User feedback for all actions
- **Form Validations**: Client and server-side validation
- **Real-time Stock Display**: Shows available quantity

## 📈 Business Logic

### Order Flow

1. Customer browses products in their tenant's shop
2. Customer selects product and quantity
3. CheckoutService validates stock availability
4. If available:
   - Lock product row (pessimistic lock)
   - Verify stock again
   - Decrement stock
   - Create order and order items
   - Calculate and record 5% platform fee
   - Commit transaction
5. If out of stock: Raise error, rollback

### Platform Fee Calculation

```ruby
platform_fee_cents = (order.total_cents * 0.05).to_i
```

- 5% of gross order amount
- Recorded in platform_ledgers table
- Aggregated in admin dashboard

## 🔒 Security Considerations

1. **SQL Injection**: Protected by Rails parameter binding
2. **Mass Assignment**: Strong parameters in controllers
3. **CSRF**: Rails CSRF tokens on all forms
4. **XSS**: ERB auto-escaping enabled
5. **Password Security**: BCrypt with salt
6. **Session Security**: Secure, HTTP-only cookies

## 🚧 Future Enhancements

- [ ] Add product images with Active Storage
- [ ] Implement shopping cart functionality
- [ ] Add payment gateway integration (Stripe)
- [ ] Email notifications for orders
- [ ] Advanced reporting and analytics
- [ ] Multi-currency support
- [ ] API endpoints for mobile apps
- [ ] Inventory management system
- [ ] Customer reviews and ratings

## 📝 Development Notes

### Adding a New Tenant

```ruby
tenant = Tenant.create!(name: "New Shop")
owner = User.create!(
  email: "owner@newshop.com",
  password: "secure_password",
  role: :shop_owner,
  tenant: tenant
)
```

### Testing Tenant Isolation

```ruby
# Always wrap tenant-specific operations
ActsAsTenant.with_tenant(tenant) do
  Product.all  # Only returns products for this tenant
end
```

### Debugging Tenant Issues

```bash
# Check current tenant in console
ActsAsTenant.current_tenant

# Bypass tenant scope temporarily
ActsAsTenant.without_tenant do
  Product.all  # Returns all products across tenants
end
```

## 🤝 Contributing

This is a demonstration project showcasing multi-tenant architecture patterns. Feel free to use it as a learning resource or starting point for your own multi-tenant applications.

## 📄 License

This project is available for educational purposes.

## 👨‍💻 Author

Developed as a technical assessment demonstrating:
- Multi-tenant SaaS architecture
- Concurrency control and race condition prevention
- Service-oriented design patterns
- Test-driven development
- Rails best practices

---

