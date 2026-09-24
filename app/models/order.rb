class Order < ApplicationRecord
  belongs_to :user, optional: true
  has_many :items, class_name: "OrderItem", dependent: :restrict_with_exception

  DELIVERY_METHODS = {
    "standard" => "Standard delivery · 2–4 days",
    "express" => "Express delivery · Next working day"
  }.freeze
  STATUSES = %w[received preparing shipped].freeze
  STATUS_LABELS = {
    "received" => "Received",
    "preparing" => "Preparing",
    "shipped" => "Shipped"
  }.freeze
  STATUS_MESSAGES = {
    "received" => "We’ll begin preparing your order shortly.",
    "preparing" => "Your bottles are being prepared.",
    "shipped" => "Your order is on its way."
  }.freeze

  validates :name, :email, :phone, :address, :city, :postal_code, :delivery_method, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :delivery_method, inclusion: { in: DELIVERY_METHODS.keys }, allow_blank: true
  validates :status, inclusion: { in: STATUSES }, allow_blank: true
  validates :reference, uniqueness: true, allow_blank: true
  validates :subtotal_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true

  def delivery_label
    DELIVERY_METHODS.fetch(delivery_method, delivery_method)
  end

  def status_label
    STATUS_LABELS.fetch(status, status)
  end

  def status_message
    STATUS_MESSAGES.fetch(status, STATUS_MESSAGES.fetch(STATUSES.first))
  end

  def advance!
    next_status = STATUSES.fetch(STATUSES.index(status || STATUSES.first) + 1, STATUSES.last)
    update!(status: next_status)
    self
  end

  def advance_to!(target_status)
    current_index = STATUSES.index(status)
    target_index = STATUSES.index(target_status.to_s)
    unless current_index && target_index == current_index + 1
      raise ArgumentError, "invalid order status transition"
    end

    update!(status: target_status)
    self
  end
end
