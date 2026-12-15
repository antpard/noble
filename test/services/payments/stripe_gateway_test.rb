require "test_helper"

class PaymentsStripeGatewayTest < ActiveSupport::TestCase
  test "parses a signed Stripe event into a provider-neutral payment event" do
    secret = "whsec_gateway_test"
    payload = JSON.generate(
      id: "evt_gateway_1", object: "event", type: "checkout.session.completed",
      data: { object: {
        id: "cs_gateway_1", object: "checkout.session", status: "complete", payment_status: "paid",
        amount_total: 2345, currency: "eur", client_reference_id: "42",
        metadata: { order_id: "42" }, payment_intent: "pi_gateway_1"
      } }
    )
    signature = signed_header(payload, secret)
    gateway = Payments::StripeGateway.new

    event = with_webhook_secret(secret) do
      gateway.parse_webhook_event(raw_body: payload, signature:)
    end

    assert_instance_of Payments::Event, event
    assert_equal "evt_gateway_1", event.id
    assert_equal :checkout_completed, event.type
    assert_equal "checkout.session", event.resource_type
    assert_equal "cs_gateway_1", event.resource_id
    assert_equal "42", event.order_id
    assert_equal "42", event.metadata_order_id
    assert_equal 2345, event.amount_cents
    assert_equal "eur", event.currency
    assert_equal "paid", event.payment_status
    assert_equal "pi_gateway_1", event.payment_intent_id
  end

  test "maps an invalid Stripe signature to the gateway error contract" do
    gateway = Payments::StripeGateway.new

    with_webhook_secret("whsec_gateway_test") do
      assert_raises(Payments::Gateway::InvalidWebhook) do
        gateway.parse_webhook_event(raw_body: "{}", signature: "t=1,v1=invalid")
      end
    end
  end

  test "maps Stripe API failures to the gateway error contract" do
    client = Object.new
    client.define_singleton_method(:v1) { self }
    client.define_singleton_method(:checkout) { self }
    client.define_singleton_method(:sessions) { self }
    client.define_singleton_method(:retrieve) { |_session_id| raise Stripe::APIConnectionError.new("offline") }
    gateway = Payments::StripeGateway.new(client:)

    assert_raises(Payments::Gateway::Error) do
      gateway.retrieve_checkout_session(session_id: "cs_gateway_offline")
    end
  end

  private

  def signed_header(payload, secret)
    timestamp = Time.now
    signature = Stripe::Webhook::Signature.compute_signature(timestamp, payload, secret)
    Stripe::Webhook::Signature.generate_header(timestamp, signature)
  end

  def with_webhook_secret(secret)
    original = ENV["STRIPE_WEBHOOK_SECRET"]
    ENV["STRIPE_WEBHOOK_SECRET"] = secret
    yield
  ensure
    ENV["STRIPE_WEBHOOK_SECRET"] = original
  end
end
