class Tenant < ApplicationRecord
  has_many :users, dependent: :restrict_with_error
  has_many :products, dependent: :destroy
  has_many :orders, dependent: :destroy

  validates :name, presence: true, uniqueness: true
end
