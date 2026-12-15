require "test_helper"

class PaymentsProcessWebhookEventTest < ActiveSupport::TestCase
  test "marks an exact paid checkout session paid once and stores its PaymentIntent" do
    order, wine = pending_order("NBL-WEBHOOK-PAID", "cs_paid_1")
    event = checkout_event("evt_paid_1", :checkout_completed, order:, session_id: "cs_paid_1", payment_status: "paid")

    process_event(event)
    process_event(event)

    assert_equal "paid", order.reload.payment_status
    assert_equal "received", order.status
    assert_equal "pi_paid_1", order.stripe_payment_intent_id
    assert_equal 2, wine.reload.stock
    assert_equal 1, StripeWebhookEvent.where(stripe_event_id: "evt_paid_1").count
  end

  test "does not mark an order paid when the Checkout Session amount differs" do
    order, wine = pending_order("NBL-WEBHOOK-AMOUNT", "cs_amount_1")
    event = checkout_event("evt_amount_1", :checkout_completed, order:, session_id: "cs_amount_1",
                           payment_status: "paid", amount_total: 2344)

    process_event(event)

    assert_equal "pending", order.reload.payment_status
    assert_equal "awaiting_payment", order.status
    assert_equal 2, wine.reload.stock
    assert_equal "ignored", StripeWebhookEvent.find_by!(stripe_event_id: "evt_amount_1").processing_status
  end

  test "does not mark an order paid when the Checkout Session currency differs" do
    order, wine = pending_order("NBL-WEBHOOK-CURRENCY", "cs_currency_1")
    event = checkout_event("evt_currency_1", :checkout_completed, order:, session_id: "cs_currency_1",
                           payment_status: "paid", currency: "usd")

    process_event(event)

    assert_equal "pending", order.reload.payment_status
    assert_equal 2, wine.reload.stock
    assert_equal "ignored", StripeWebhookEvent.find_by!(stripe_event_id: "evt_currency_1").processing_status
  end

  test "does not mark an order paid when the Session's internal order reference differs" do
    order, wine = pending_order("NBL-WEBHOOK-METADATA", "cs_metadata_1")
    event = checkout_event("evt_metadata_1", :checkout_completed, order:, session_id: "cs_metadata_1",
                           payment_status: "paid", metadata_order_id: "999999")

    process_event(event)

    assert_equal "pending", order.reload.payment_status
    assert_equal 2, wine.reload.stock
    assert_equal "ignored", StripeWebhookEvent.find_by!(stripe_event_id: "evt_metadata_1").processing_status
  end

  test "does not process an event from an earlier Checkout Session attempt" do
    order, wine = pending_order("NBL-WEBHOOK-STALE", "cs_current_1")
    event = checkout_event("evt_stale_1", :checkout_completed, order:, session_id: "cs_old_1", payment_status: "paid")

    process_event(event)

    assert_equal "pending", order.reload.payment_status
    assert_equal 2, wine.reload.stock
    assert_equal "ignored", StripeWebhookEvent.find_by!(stripe_event_id: "evt_stale_1").processing_status
  end

  test "async payment success confirms only a paid EUR session" do
    order, = pending_order("NBL-WEBHOOK-ASYNC-PAID", "cs_async_paid_1")
    event = checkout_event("evt_async_paid_1", :checkout_completed, order:,
                          session_id: "cs_async_paid_1", payment_status: "paid")

    process_event(event)

    assert_equal "paid", order.reload.payment_status
  end

  test "async payment failure releases stock once" do
    order, wine = pending_order("NBL-WEBHOOK-ASYNC-FAILED", "cs_async_failed_1")
    event = checkout_event("evt_async_failed_1", :checkout_failed, order:,
                           session_id: "cs_async_failed_1", payment_status: "unpaid")

    process_event(event)

    assert_equal "failed", order.reload.payment_status
    assert_equal "cancelled", order.status
    assert_equal 3, wine.reload.stock
  end

  test "expired Checkout Sessions close pending orders and release stock" do
    order, wine = pending_order("NBL-WEBHOOK-EXPIRED", "cs_expired_1")
    event = checkout_event("evt_expired_1", :checkout_expired, order:,
                           session_id: "cs_expired_1", payment_status: "unpaid", session_status: "expired")

    process_event(event)

    assert_equal "expired", order.reload.payment_status
    assert_equal "cancelled", order.status
    assert_equal 3, wine.reload.stock
  end

  test "full charge refunds update the matching paid order" do
    order, = pending_order("NBL-WEBHOOK-REFUND", "cs_refund_1")
    paid_event = checkout_event("evt_refund_paid_1", :checkout_completed, order:,
                                session_id: "cs_refund_1", payment_status: "paid")
    process_event(paid_event)
    refund_event = event("evt_full_refund_1", :refund_updated, {
      id: "ch_refund_1", object: "charge", amount: 2345, amount_refunded: 2345,
      currency: "eur", refunded: true, payment_intent: "pi_paid_1"
    })

    process_event(refund_event)
    process_event(refund_event)

    assert_equal "refunded", order.reload.payment_status
    assert_equal 1, StripeWebhookEvent.where(stripe_event_id: "evt_full_refund_1").count
  end

  test "partial refunds do not change the payment state" do
    order, = pending_order("NBL-WEBHOOK-PARTIAL", "cs_partial_1")
    process_event(checkout_event("evt_partial_paid_1", :checkout_completed, order:,
                                 session_id: "cs_partial_1", payment_status: "paid"))
    refund_event = event("evt_partial_refund_1", :refund_updated, {
      id: "ch_partial_1", object: "charge", amount: 2345, amount_refunded: 1000,
      currency: "eur", refunded: false, payment_intent: "pi_paid_1"
    })

    process_event(refund_event)

    assert_equal "paid", order.reload.payment_status
    assert_equal "ignored", StripeWebhookEvent.find_by!(stripe_event_id: "evt_partial_refund_1").processing_status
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

  def process_event(event)
    Payments::ProcessWebhookEvent.call(event:)
  end

  def checkout_event(id, type, order:, session_id:, payment_status:, amount_total: 2345, session_status: "complete",
                     currency: "eur", metadata_order_id: order.id.to_s)
    Payments::Event.new(
      id:, type:, resource_type: "checkout.session", resource_id: session_id,
      order_id: order.id.to_s, metadata_order_id:, status: session_status, payment_status:,
      amount_cents: amount_total, currency:, payment_intent_id: "pi_paid_1",
      refunded: nil, amount_refunded_cents: nil
    )
  end

  def event(id, type, object)
    Payments::Event.new(
      id:, type:, resource_type: object.fetch(:object), resource_id: object.fetch(:id),
      order_id: nil, metadata_order_id: nil, status: nil, payment_status: nil,
      amount_cents: object.fetch(:amount), currency: object.fetch(:currency),
      payment_intent_id: object.fetch(:payment_intent), refunded: object.fetch(:refunded),
      amount_refunded_cents: object.fetch(:amount_refunded)
    )
  end
end
