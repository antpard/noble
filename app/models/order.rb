class Order < ApplicationRecord
  has_many :items, class_name: "OrderItem", dependent: :restrict_with_exception

  DELIVERY_METHODS = {
    "standard" => "Standard delivery · 2–4 days",
    "express" => "Express delivery · Next working day"
  }.freeze

  validates :name, :email, :phone, :address, :city, :postal_code, :delivery_method, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :delivery_method, inclusion: { in: DELIVERY_METHODS.keys }, allow_blank: true
  validates :reference, uniqueness: true, allow_blank: true
  validates :subtotal_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true

  def delivery_label
    DELIVERY_METHODS.fetch(delivery_method, delivery_method)
  end
end
