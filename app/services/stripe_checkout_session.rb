class StripeCheckoutSession
  class Error < StandardError; end
  class ConfigurationError < Error; end

  def self.create(order:, client: nil)
    new(order:, client:).create
  end

  def self.retrieve(session_id:, client: nil)
    stripe_client(client).v1.checkout.sessions.retrieve(session_id)
  end

  def self.expire(session_id:, client: nil)
    stripe_client(client).v1.checkout.sessions.expire(session_id)
  end

  def self.stripe_client(client)
    return client if client

    key = ENV["STRIPE_SECRET_KEY"]
    raise ConfigurationError, "STRIPE_SECRET_KEY must be configured" if key.blank?

    Stripe::StripeClient.new(key)
  end

  def initialize(order:, client:)
    @order = order
    @client = client
  end

  def create
    unless @order.payment_status == "pending" && @order.status == "awaiting_payment" && @order.reservation_expires_at&.future?
      raise Error, "Order is not awaiting payment."
    end
    raise Error, "Order has no purchasable items." if @order.items.empty?

    client = self.class.stripe_client(@client)
    response = client.v1.checkout.sessions.create(payload, { idempotency_key: })
    raise Error, "Stripe did not return a hosted checkout URL." if response.id.blank? || response.url.blank?

    @order.update!(stripe_checkout_session_id: response.id)
    response
  end

  private

  def payload
    {
      mode: "payment",
      payment_method_types: [ "card" ],
      customer_email: @order.email,
      client_reference_id: @order.id.to_s,
      metadata: { order_id: @order.id.to_s },
      line_items:,
      success_url: "#{base_url}/orders/#{@order.reference}/confirmation?session_id={CHECKOUT_SESSION_ID}",
      cancel_url: "#{base_url}/orders/#{@order.reference}/confirmation?payment_cancelled=1"
    }
  end

  def line_items
    order_items = @order.items.to_a
    item_lines = order_items.map do |item|
      {
        quantity: item.quantity,
        price_data: {
          currency: "eur",
          unit_amount: item.unit_price_cents,
          product_data: { name: "#{item.name} · #{item.producer}" }
        }
      }
    end
    saved_subtotal = order_items.sum(&:line_total_cents)
    checkout_total = order_items.sum { |item| item.unit_price_cents * item.quantity } + @order.shipping_cents
    unless saved_subtotal == @order.subtotal_cents && checkout_total == @order.total_cents
      raise Error, "Order lines do not match the persisted total."
    end

    return item_lines if @order.shipping_cents.zero?

    item_lines << {
      quantity: 1,
      price_data: {
        currency: "eur",
        unit_amount: @order.shipping_cents,
        product_data: { name: @order.delivery_label }
      }
    }
  end

  def base_url
    value = ENV.fetch("NOBLE_BASE_URL") { raise ConfigurationError, "NOBLE_BASE_URL must be configured" }
    uri = URI.parse(value)
    valid_scheme = uri.scheme.in?(%w[http https])
    valid_origin = uri.host.present? && uri.userinfo.nil? && uri.query.nil? && uri.fragment.nil? && uri.path.in?([ "", "/" ])
    https_required = !Rails.env.production? || uri.scheme == "https"
    raise ConfigurationError, "NOBLE_BASE_URL must be a trusted absolute HTTP(S) origin" unless valid_scheme && valid_origin && https_required

    "#{uri.scheme}://#{uri.host}#{":#{uri.port}" unless uri.port == uri.default_port}"
  rescue URI::InvalidURIError
    raise ConfigurationError, "NOBLE_BASE_URL must be a trusted absolute HTTP(S) origin"
  end

  def idempotency_key
    "order-#{@order.id}-#{@order.reservation_expires_at.to_f}"
  end
end
