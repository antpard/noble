require "test_helper"

class ExpirePendingOrdersJobTest < ActiveJob::TestCase
  test "expires an open Stripe Session before releasing due reserved stock" do
    order, wine = pending_order("NBL-JOB-EXPIRE", "cs_job_expire_1", reservation_expires_at: 1.minute.ago)
    payment_open = Payments::CheckoutSession.new(id: "cs_job_expire_1", url: nil, status: "open", payment_status: "unpaid")
    payment_expired = Payments::CheckoutSession.new(id: "cs_job_expire_1", url: nil, status: "expired", payment_status: "unpaid")
    expired_ids = []
    retrieved_ids = []

    with_stripe_session_methods(
      retrieve: ->(session_id:) { retrieved_ids << session_id; payment_open },
      expire: ->(session_id:) { expired_ids << session_id; payment_expired }
    ) do
      perform_expiry_job
    end

    assert_equal [ "cs_job_expire_1" ], expired_ids
    assert_equal [ "cs_job_expire_1" ], retrieved_ids
    assert_equal "expired", order.reload.payment_status
    assert_equal "cancelled", order.status
    assert_equal 3, wine.reload.stock
  end

  test "does not release stock when Stripe reports the Session already paid" do
    order, wine = pending_order("NBL-JOB-PAID", "cs_job_paid_1", reservation_expires_at: 1.minute.ago)
    payment_complete = Payments::CheckoutSession.new(id: "cs_job_paid_1", url: nil, status: "complete", payment_status: "paid")
    expire_called = false

    with_stripe_session_methods(
      retrieve: ->(session_id:) { payment_complete },
      expire: ->(session_id:) { expire_called = true; payment_complete }
    ) do
      perform_expiry_job
    end

    assert_not expire_called
    assert_equal "pending", order.reload.payment_status
    assert_equal 2, wine.reload.stock
  end

  test "keeps a reservation when Stripe cannot be reached" do
    order, wine = pending_order("NBL-JOB-OUTAGE", "cs_job_outage_1", reservation_expires_at: 1.minute.ago)

    with_stripe_session_methods(
      retrieve: ->(session_id:) { raise Payments::Gateway::Error, "offline" },
      expire: ->(session_id:) { flunk "an unreachable Stripe Session must not be expired" }
    ) do
      perform_expiry_job
    end

    assert_equal "pending", order.reload.payment_status
    assert_equal 2, wine.reload.stock
  end

  private

  def pending_order(reference, session_id, reservation_expires_at:)
    wine = wines(:rioja)
    order = Order.create!(
      reference:, user: users(:one), name: "Ana García", email: "ana@example.com", phone: "+34 600 000 000",
      address: "Calle del Vino 7", city: "Madrid", postal_code: "28001", delivery_method: "standard",
      subtotal_cents: 1850, shipping_cents: 495, total_cents: 2345, status: "awaiting_payment",
      payment_status: "pending", stripe_checkout_session_id: session_id, reservation_expires_at:
    )
    order.items.create!(wine:, name: wine.name, producer: wine.producer, quantity: 1,
                        unit_price_cents: 1850, line_total_cents: 1850)
    wine.update!(stock: wine.stock - 1)
    [ order, wine ]
  end

  def perform_expiry_job
    flunk "ExpirePendingOrdersJob must reconcile due orders" unless Object.const_defined?("ExpirePendingOrdersJob")

    ExpirePendingOrdersJob.perform_now
  end

  def with_stripe_session_methods(retrieve:, expire:)
    gateway = Object.new
    gateway.define_singleton_method(:retrieve_checkout_session, retrieve)
    gateway.define_singleton_method(:expire_checkout_session, expire)
    with_payment_gateway(gateway) { yield }
  end
end
