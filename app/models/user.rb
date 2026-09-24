class User < ApplicationRecord
  ROLES = %w[customer admin].freeze

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :orders, dependent: :nullify
  has_many :admin_audit_events, dependent: :restrict_with_exception

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :name, presence: true
  validates :role, inclusion: { in: ROLES }
  validates :email_address, format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: true
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :phone, length: { maximum: 40 }, allow_blank: true

  def admin?
    role == "admin"
  end
end
