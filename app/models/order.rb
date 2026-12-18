class Order < ApplicationRecord
  before_validation :set_legacy_total, if: -> { total_cents.nil? && subtotal_cents.present? }

  belongs_to :user, optional: true
  has_many :items, class_name: "OrderItem", dependent: :restrict_with_exception

  DELIVERY_METHODS = {
    "standard" => "Standard delivery · 2–4 days",
    "express" => "Express delivery · Next working day"
  }.freeze
  STATUSES = %w[awaiting_payment received preparing shipped cancelled].freeze
  FULFILLMENT_STATUSES = %w[received preparing shipped].freeze
  STATUS_LABELS = {
    "awaiting_payment" => "Awaiting payment",
    "received" => "Received",
    "preparing" => "Preparing",
    "shipped" => "Shipped",
    "cancelled" => "Cancelled"
  }.freeze
  STATUS_MESSAGES = {
    "awaiting_payment" => "Complete payment to confirm your order.",
    "received" => "We’ll begin preparing your order shortly.",
    "preparing" => "Your bottles are being prepared.",
    "shipped" => "Your order is on its way.",
    "cancelled" => "This order is no longer active."
  }.freeze
  PAYMENT_STATUSES = %w[pending paid failed expired refunded].freeze
  PAYMENT_STATUS_LABELS = {
    "pending" => "Payment pending",
    "paid" => "Paid",
    "failed" => "Payment failed",
    "expired" => "Payment expired",
    "refunded" => "Refunded"
  }.freeze
  PAYMENT_STATUS_MESSAGES = {
    "pending" => "Payment has not been confirmed yet. This page will update after Stripe confirms it.",
    "paid" => "Payment received. We’ll begin preparing your order shortly.",
    "failed" => "Payment was not completed. You can try again securely.",
    "expired" => "This payment session expired. You can start a new secure payment.",
    "refunded" => "This order has been refunded. Contact Noble if you need help."
  }.freeze

  validates :name, :email, :phone, :address, :city, :postal_code, :delivery_method, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :delivery_method, inclusion: { in: DELIVERY_METHODS.keys }, allow_blank: true
  validates :status, inclusion: { in: STATUSES }, allow_blank: true
  validates :reference, uniqueness: true, allow_blank: true
  validates :subtotal_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validates :shipping_cents, :total_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validates :payment_status, inclusion: { in: PAYMENT_STATUSES }, allow_blank: true
  validates :stripe_checkout_session_id, uniqueness: true, allow_nil: true
  validate :total_matches_subtotal_and_shipping

  def delivery_label
    I18n.t("checkout.#{delivery_method}_delivery", default: DELIVERY_METHODS.fetch(delivery_method, delivery_method))
  end

  def status_label
    I18n.t("order.status.#{status}", default: STATUS_LABELS.fetch(status, status))
  end

  def status_message
    I18n.t("order.status_message.#{status}", default: STATUS_MESSAGES.fetch(status, STATUS_MESSAGES.fetch(STATUSES.first)))
  end

  def payment_status_label
    I18n.t("order.payment_status.#{payment_status}", default: PAYMENT_STATUS_LABELS.fetch(payment_status, payment_status))
  end

  def payment_status_message
    I18n.t("order.payment_message.#{payment_status}", default: PAYMENT_STATUS_MESSAGES.fetch(payment_status, "Payment status is being checked."))
  end

  def advance!
    raise ArgumentError, "only paid orders can be prepared" unless payment_status == "paid" && FULFILLMENT_STATUSES.include?(status)

    next_status = FULFILLMENT_STATUSES.fetch(FULFILLMENT_STATUSES.index(status) + 1, FULFILLMENT_STATUSES.last)
    update!(status: next_status)
    self
  end

  def advance_to!(target_status)
    raise ArgumentError, "only paid orders can be prepared" unless payment_status == "paid"

    current_index = FULFILLMENT_STATUSES.index(status)
    target_index = FULFILLMENT_STATUSES.index(target_status.to_s)
    unless current_index && target_index == current_index + 1
      raise ArgumentError, "invalid order status transition"
    end

    update!(status: target_status)
    self
  end

  def mark_paid!
    with_lock do
      return self if payment_status == "paid"
      raise ArgumentError, "order is not awaiting payment" unless payment_status == "pending" && status == "awaiting_payment"

      update!(payment_status: "paid", status: "received", paid_at: Time.current)
    end
    self
  end

  def fail_payment!
    close_pending_payment!("failed")
  end

  def expire_payment!
    close_pending_payment!("expired")
  end

  def mark_refunded!
    with_lock do
      return self if payment_status == "refunded"
      raise ArgumentError, "only paid orders can be refunded" unless payment_status == "paid"

      update!(payment_status: "refunded")
    end
    self
  end

  def release_reservation!
    with_lock do
      return self if stock_released_at
      raise ArgumentError, "only closed unpaid orders can release stock" unless payment_status.in?(%w[failed expired])

      items.includes(:wine).order(:wine_id).each do |item|
        wine = Wine.lock.find(item.wine_id)
        wine.update!(stock: wine.stock + item.quantity)
      end
      update!(stock_released_at: Time.current)
    end
    self
  end

  private

  def set_legacy_total
    self.shipping_cents ||= 0
    self.total_cents = subtotal_cents + shipping_cents
  end

  def total_matches_subtotal_and_shipping
    return if subtotal_cents.nil? || shipping_cents.nil? || total_cents == subtotal_cents + shipping_cents

    errors.add(:total_cents, "must equal the subtotal plus delivery")
  end

  def close_pending_payment!(new_payment_status)
    with_lock do
      return self if payment_status == new_payment_status
      return self unless payment_status == "pending" && status == "awaiting_payment"

      update!(payment_status: new_payment_status, status: "cancelled")
      release_reservation!
    end
    self
  end
end
