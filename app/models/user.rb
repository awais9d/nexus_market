class User < ApplicationRecord
  belongs_to :tenant, optional: true
  has_many :orders, dependent: :destroy

  has_secure_password

  enum role: {
    super_admin: 0,
    shop_owner: 1,
    customer: 2
  }

  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :role, presence: true
  validates :tenant, presence: true, unless: :super_admin?

  before_validation :normalize_email

  scope :shop_owners, -> { where(role: :shop_owner) }
  scope :customers, -> { where(role: :customer) }
  scope :for_tenant, ->(tenant) { where(tenant: tenant) }

  private

  def normalize_email
    self.email = email.downcase.strip if email.present?
  end
end
