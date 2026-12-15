module Payments
  class StripeGateway < Gateway
    EVENT_TYPES = {
      "checkout.session.completed" => :checkout_completed,
      "checkout.session.async_payment_succeeded" => :checkout_completed,
      "checkout.session.async_payment_failed" => :checkout_failed,
      "checkout.session.expired" => :checkout_expired,
      "charge.refunded" => :refund_updated
    }.freeze

    def initialize(client: nil)
      @client = client
    end

    def create_checkout_session(order:)
      unless order.payment_status == "pending" && order.status == "awaiting_payment" && order.reservation_expires_at&.future?
        raise Error, "Order is not awaiting payment."
      end
      raise Error, "Order has no purchasable items." if order.items.empty?

      response = stripe_client.v1.checkout.sessions.create(checkout_payload(order), { idempotency_key: idempotency_key(order) })
      raise Error, "Stripe did not return a hosted checkout URL." if response.id.blank? || response.url.blank?

      order.update!(stripe_checkout_session_id: response.id)
      checkout_session(response)
    rescue Stripe::StripeError => error
      raise Error, error.message
    end

    def retrieve_checkout_session(session_id:)
      checkout_session(stripe_client.v1.checkout.sessions.retrieve(session_id))
    rescue Stripe::StripeError => error
      raise Error, error.message
    end

    def expire_checkout_session(session_id:)
      checkout_session(stripe_client.v1.checkout.sessions.expire(session_id))
    rescue Stripe::StripeError => error
      raise Error, error.message
    end

    def parse_webhook_event(raw_body:, signature:)
      stripe_event = Stripe::Webhook.construct_event(raw_body, signature, webhook_secret)
      stripe_object = stripe_event.data.object
      resource_type = stripe_object&.object.to_s

      Event.new(
        id: stripe_event.id,
        type: EVENT_TYPES.fetch(stripe_event.type, :unsupported),
        resource_type:,
        resource_id: stripe_attribute(stripe_object, :id),
        order_id: stripe_attribute(stripe_object, :client_reference_id),
        metadata_order_id: stripe_attribute(stripe_attribute(stripe_object, :metadata), :order_id),
        status: stripe_attribute(stripe_object, :status),
        payment_status: stripe_attribute(stripe_object, :payment_status),
        amount_cents: stripe_attribute(stripe_object, resource_type == "charge" ? :amount : :amount_total),
        currency: stripe_attribute(stripe_object, :currency),
        payment_intent_id: stripe_id(stripe_attribute(stripe_object, :payment_intent)),
        refunded: stripe_attribute(stripe_object, :refunded),
        amount_refunded_cents: stripe_attribute(stripe_object, :amount_refunded)
      )
    rescue Stripe::SignatureVerificationError, JSON::ParserError => error
      raise InvalidWebhook, error.message
    rescue Stripe::StripeError => error
      raise Error, error.message
    end

    private

    def stripe_client
      return @client if @client

      key = ENV["STRIPE_SECRET_KEY"]
      raise ConfigurationError, "STRIPE_SECRET_KEY must be configured" if key.blank?

      Stripe::StripeClient.new(key)
    end

    def webhook_secret
      secret = ENV["STRIPE_WEBHOOK_SECRET"]
      raise ConfigurationError, "STRIPE_WEBHOOK_SECRET must be configured" if secret.blank?

      secret
    end

    def checkout_payload(order)
      {
        mode: "payment",
        customer_email: order.email,
        client_reference_id: order.id.to_s,
        metadata: { order_id: order.id.to_s },
        line_items: line_items(order),
        success_url: "#{base_url}/orders/#{order.reference}/confirmation?session_id={CHECKOUT_SESSION_ID}",
        cancel_url: "#{base_url}/orders/#{order.reference}/confirmation?payment_cancelled=1"
      }
    end

    def line_items(order)
      order_items = order.items.to_a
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
      checkout_total = order_items.sum { |item| item.unit_price_cents * item.quantity } + order.shipping_cents
      unless saved_subtotal == order.subtotal_cents && checkout_total == order.total_cents
        raise Error, "Order lines do not match the persisted total."
      end

      return item_lines if order.shipping_cents.zero?

      item_lines << {
        quantity: 1,
        price_data: {
          currency: "eur",
          unit_amount: order.shipping_cents,
          product_data: { name: order.delivery_label }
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

    def idempotency_key(order)
      "order-#{order.id}-#{order.reservation_expires_at.to_f}"
    end

    def stripe_id(value)
      value.respond_to?(:id) ? value.id : value
    end

    def checkout_session(response)
      CheckoutSession.new(
        id: stripe_attribute(response, :id),
        url: stripe_attribute(response, :url),
        status: stripe_attribute(response, :status),
        payment_status: stripe_attribute(response, :payment_status)
      )
    end

    def stripe_attribute(object, name)
      object.public_send(name) if object&.respond_to?(name)
    end
  end
end
