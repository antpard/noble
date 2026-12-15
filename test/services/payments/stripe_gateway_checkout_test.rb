require "test_helper"

class PaymentsStripeGatewayCheckoutTest < ActiveSupport::TestCase
  test "creates EUR payment lines from persisted order snapshots and saves the Stripe session" do
    user = users(:one)
    wine = wines(:rioja)
    order = Order.create!(
      reference: "NBL-STRIPE-SESSION", user:, name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid", postal_code: "28001",
      delivery_method: "standard", subtotal_cents: 3700, shipping_cents: 495, total_cents: 4195,
      status: "awaiting_payment", payment_status: "pending", reservation_expires_at: 30.minutes.from_now
    )
    order.items.create!(wine:, name: "Saved label", producer: "Saved producer", quantity: 2,
                        unit_price_cents: 1850, line_total_cents: 3700)
    client = FakeStripeClient.new

    with_base_url("https://shop.example.test") do
      session = Payments::StripeGateway.new(client:).create_checkout_session(order:)

      assert_equal "cs_test_noble_123", session.id
      assert_equal "https://checkout.stripe.com/c/pay/cs_test_noble_123", session.url
      assert_equal "payment", client.payload.fetch(:mode)
      refute client.payload.key?(:payment_method_types)
      assert_equal "ana@example.com", client.payload.fetch(:customer_email)
      assert_equal order.id.to_s, client.payload.fetch(:client_reference_id)
      assert_equal({ order_id: order.id.to_s }, client.payload.fetch(:metadata))
      assert_equal [
        { quantity: 2, price_data: { currency: "eur", unit_amount: 1850, product_data: { name: "Saved label · Saved producer" } } },
        { quantity: 1, price_data: { currency: "eur", unit_amount: 495, product_data: { name: "Standard delivery · 2–4 days" } } }
      ], client.payload.fetch(:line_items)
      assert_match %r{\Ahttps://shop\.example\.test/orders/#{order.reference}/confirmation\?session_id=\{CHECKOUT_SESSION_ID\}\z}, client.payload.fetch(:success_url)
      assert_match %r{\Ahttps://shop\.example\.test/orders/#{order.reference}/confirmation\?payment_cancelled=1\z}, client.payload.fetch(:cancel_url)
      assert_equal "order-#{order.id}-#{order.reservation_expires_at.to_f}", client.request_options.fetch(:idempotency_key)
      assert_equal "cs_test_noble_123", order.reload.stripe_checkout_session_id
      refute client.payload.key?(:payment_method_data)
    end
  end

  test "rejects Stripe amounts when persisted order lines no longer match the order total" do
    user = users(:one)
    wine = wines(:rioja)
    order = Order.create!(
      reference: "NBL-STRIPE-MISMATCH", user:, name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid", postal_code: "28001",
      delivery_method: "standard", subtotal_cents: 3700, shipping_cents: 495, total_cents: 4195,
      status: "awaiting_payment", payment_status: "pending", reservation_expires_at: 30.minutes.from_now
    )
    item = order.items.create!(wine:, name: "Saved label", producer: "Saved producer", quantity: 2,
                               unit_price_cents: 1850, line_total_cents: 3700)
    item.update!(line_total_cents: 3600)
    client = FakeStripeClient.new

    with_base_url("https://shop.example.test") do
      assert_raises(Payments::Gateway::Error) do
        Payments::StripeGateway.new(client:).create_checkout_session(order:)
      end
    end

    assert_nil client.payload
  end

  private

  def with_base_url(value)
    previous = ENV["NOBLE_BASE_URL"]
    ENV["NOBLE_BASE_URL"] = value
    yield
  ensure
    ENV["NOBLE_BASE_URL"] = previous
  end

  class FakeStripeClient
    attr_reader :payload, :request_options

    def v1 = self
    def checkout = self
    def sessions = self

    def create(payload, request_options)
      @payload = payload
      @request_options = request_options
      Struct.new(:id, :url).new("cs_test_noble_123", "https://checkout.stripe.com/c/pay/cs_test_noble_123")
    end
  end
end
