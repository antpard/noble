require "test_helper"

class StripeWebhooksControllerTest < ActionDispatch::IntegrationTest
  test "a valid raw-body signature processes a paid Checkout Session without a customer session" do
    order, = pending_order("NBL-SIGNED-WEBHOOK", "cs_signed_1")
    payload = checkout_payload("evt_signed_1", order)

    post "/stripe/webhooks", params: payload, headers: signed_headers(payload)

    assert_response :ok
    assert_equal "paid", order.reload.payment_status
  end

  test "an invalid signature is rejected without changing the order" do
    order, = pending_order("NBL-BAD-SIGNATURE", "cs_bad_signature_1")
    payload = checkout_payload("evt_bad_signature_1", order)
    headers = { "CONTENT_TYPE" => "application/json", "Stripe-Signature" => "t=#{Time.now.to_i},v1=invalid" }

    post "/stripe/webhooks", params: payload, headers: headers

    assert_response :bad_request
    assert_equal "pending", order.reload.payment_status
    assert_equal 0, StripeWebhookEvent.count
  end

  test "a malformed body with a valid signature is rejected" do
    payload = "{"

    post "/stripe/webhooks", params: payload, headers: signed_headers(payload)

    assert_response :bad_request
    assert_equal 0, StripeWebhookEvent.count
  end

  test "duplicate signed event delivery is acknowledged and persisted once" do
    order, = pending_order("NBL-DUPLICATE-WEBHOOK", "cs_duplicate_1")
    payload = checkout_payload("evt_duplicate_1", order)
    headers = signed_headers(payload)

    2.times { post "/stripe/webhooks", params: payload, headers: headers }

    assert_response :ok
    assert_equal "paid", order.reload.payment_status
    assert_equal 1, StripeWebhookEvent.where(stripe_event_id: "evt_duplicate_1").count
  end

  private

  def pending_order(reference, session_id)
    wine = wines(:rioja)
    order = Order.create!(
      reference:, user: users(:one), name: "Ana García", email: "ana@example.com", phone: "+34 600 000 000",
      address: "Calle del Vino 7", city: "Madrid", postal_code: "28001", delivery_method: "standard",
      subtotal_cents: 1850, shipping_cents: 495, total_cents: 2345, status: "awaiting_payment",
      payment_status: "pending", stripe_checkout_session_id: session_id, reservation_expires_at: 30.minutes.from_now
    )
    order.items.create!(wine:, name: wine.name, producer: wine.producer, quantity: 1,
                        unit_price_cents: 1850, line_total_cents: 1850)
    wine.update!(stock: wine.stock - 1)
    [ order, wine ]
  end

  def checkout_payload(event_id, order)
    JSON.generate(
      id: event_id, object: "event", type: "checkout.session.completed",
      data: { object: {
        id: order.stripe_checkout_session_id, object: "checkout.session", status: "complete",
        payment_status: "paid", amount_total: order.total_cents, currency: "eur",
        client_reference_id: order.id.to_s, metadata: { order_id: order.id.to_s }, payment_intent: "pi_signed_1"
      } }
    )
  end

  def signed_headers(payload)
    timestamp = Time.now
    signature = Stripe::Webhook::Signature.compute_signature(timestamp, payload, ENV.fetch("STRIPE_WEBHOOK_SECRET"))
    {
      "CONTENT_TYPE" => "application/json",
      "Stripe-Signature" => Stripe::Webhook::Signature.generate_header(timestamp, signature)
    }
  end
end
