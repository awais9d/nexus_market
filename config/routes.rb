Rails.application.routes.draw do
  root 'home#index'

  # Authentication
  get    'login',  to: 'sessions#new'
  post   'login',  to: 'sessions#create'
  delete 'logout', to: 'sessions#destroy'

  # Products (Shop Owner CRUD + Customer browsing)
  resources :products

  # Orders
  resources :orders, only: [:index, :show, :create]

  # Admin namespace (Super Admin only)
  namespace :admin do
    get 'dashboard', to: 'dashboard#index'
  end

  # Tenants (Super Admin only)
  resources :tenants, only: [:index, :new, :create, :show]
end
