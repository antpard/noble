class OrderCheckout
  class Unavailable < StandardError; end
  class ConfigurationError < StandardError; end

  def self.call!(user:, attributes:, cart_state:)
    new(user:, attributes:, cart_state:).call!
  end

  def self.retry!(order:)
    new(user: order.user, attributes: {}, cart_state: {}).retry!(order:)
  end

  def initialize(user:, attributes:, cart_state:)
    @user = user
    @attributes = attributes.to_h.stringify_keys
    @cart_state = cart_state.to_h
  end

  def call!
    raise Unavailable, I18n.t("order_checkout_errors.delivery_outside_coverage") unless SpainDeliveryCoverage.covers?(@attributes["postal_code"])
    raise Unavailable, I18n.t("order_checkout_errors.delivery_method_unavailable") unless Order::DELIVERY_METHODS.key?(@attributes["delivery_method"])

    order = nil
    Order.transaction do
      locked_lines = lock_cart_lines
      shipping_cents = delivery_price_cents(@attributes.fetch("delivery_method"))
      subtotal_cents = locked_lines.sum { |wine, quantity| wine.price_cents * quantity }
      validate_user_details!
      order = Order.create!(
        reference: "NBL-#{SecureRandom.hex(16).upcase}",
        **@attributes.symbolize_keys,
        subtotal_cents:,
        shipping_cents:,
        total_cents: subtotal_cents + shipping_cents,
        status: "awaiting_payment",
        payment_status: "pending",
        reservation_expires_at: reservation_deadline,
        user: @user
      )
      persist_items_and_reserve!(order, locked_lines)
    end
    order
  end

  def retry!(order:)
    Order.transaction do
      order.lock!
      unless order.payment_status.in?(%w[failed expired]) && order.status == "cancelled"
        raise Unavailable, I18n.t("order_checkout_errors.retry_unavailable")
      end

      locked_lines = order.items.includes(:wine).order(:wine_id).map do |item|
        wine = Wine.lock.find(item.wine_id)
        raise Unavailable, I18n.t("order_checkout_errors.bottles_unavailable") if wine.stock < item.quantity

        [ wine, item.quantity ]
      end
      locked_lines.each { |wine, quantity| wine.update!(stock: wine.stock - quantity) }
      order.update!(payment_status: "pending", status: "awaiting_payment", reservation_expires_at: reservation_deadline,
                    stock_released_at: nil, paid_at: nil, stripe_checkout_session_id: nil, stripe_payment_intent_id: nil)
    end
    order
  end

  private

  def lock_cart_lines
    raise Unavailable, I18n.t("order_checkout_errors.cart_invalid") if @cart_state.empty?

    parsed = @cart_state.map do |wine_id, raw_quantity|
      quantity = Integer(raw_quantity, exception: false)
      raise Unavailable, I18n.t("order_checkout_errors.cart_invalid") unless quantity&.positive?

      [ Integer(wine_id, exception: false), quantity ]
    end
    raise Unavailable, I18n.t("order_checkout_errors.cart_invalid") if parsed.any? { |id, _| id.nil? }

    wines = Wine.where(id: parsed.map(&:first)).order(:id).lock.index_by(&:id)
    raise Unavailable, I18n.t("order_checkout_errors.bottles_unavailable") unless wines.size == parsed.size

    parsed.map do |id, quantity|
      wine = wines.fetch(id)
      raise Unavailable, I18n.t("order_checkout_errors.bottles_unavailable") unless wine.active? && wine.stock >= quantity

      [ wine, quantity ]
    end
  end

  def persist_items_and_reserve!(order, locked_lines)
    locked_lines.each do |wine, quantity|
      order.items.create!(
        wine:, name: wine.name, producer: wine.producer, quantity:,
        unit_price_cents: wine.price_cents, line_total_cents: wine.price_cents * quantity
      )
      wine.update!(stock: wine.stock - quantity)
    end
  end

  def validate_user_details!
    details = { name: @attributes["name"], email_address: @attributes["email"], phone: @attributes["phone"] }
    raise Unavailable, I18n.t("order_checkout_errors.contact_invalid") unless @user.update(details)
  end

  def delivery_price_cents(method)
    key = method == "standard" ? "NOBLE_STANDARD_DELIVERY_CENTS" : "NOBLE_EXPRESS_DELIVERY_CENTS"
    value = ENV.fetch(key) { raise ConfigurationError, "#{key} must be configured" }
    cents = Integer(value, exception: false)
    raise ConfigurationError, "#{key} must be a non-negative integer" unless cents && cents >= 0

    cents
  end

  def reservation_deadline
    minutes = Integer(ENV.fetch("NOBLE_CHECKOUT_RESERVATION_MINUTES") { raise ConfigurationError, "NOBLE_CHECKOUT_RESERVATION_MINUTES must be configured" }, exception: false)
    raise ConfigurationError, "NOBLE_CHECKOUT_RESERVATION_MINUTES must be positive" unless minutes&.positive?

    minutes.minutes.from_now
  end
end
