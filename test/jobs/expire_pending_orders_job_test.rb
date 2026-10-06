require "test_helper"

class ExpirePendingOrdersJobTest < ActiveJob::TestCase
  test "expires an open Stripe Session before releasing due reserved stock" do
    order, wine = pending_order("NBL-JOB-EXPIRE", "cs_job_expire_1", reservation_expires_at: 1.minute.ago)
    stripe_open = Struct.new(:status, :payment_status).new("open", "unpaid")
    stripe_expired = Struct.new(:status, :payment_status).new("expired", "unpaid")
    expired_ids = []
    retrieved_ids = []

    with_stripe_session_methods(
      retrieve: ->(session_id:) { retrieved_ids << session_id; stripe_open },
      expire: ->(session_id:) { expired_ids << session_id; stripe_expired }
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
    stripe_complete = Struct.new(:status, :payment_status).new("complete", "paid")
    expire_called = false

    with_stripe_session_methods(
      retrieve: ->(session_id:) { stripe_complete },
      expire: ->(session_id:) { expire_called = true; stripe_complete }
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
      retrieve: ->(session_id:) { raise Stripe::APIConnectionError.new("offline") },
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
    singleton = StripeCheckoutSession.singleton_class
    originals = {}
    %i[retrieve expire].each do |name|
      originals[name] = singleton.instance_method(name) if singleton.method_defined?(name)
    end
    singleton.define_method(:retrieve, retrieve)
    singleton.define_method(:expire, expire)
    yield
  ensure
    %i[retrieve expire].each do |name|
      originals.key?(name) ? singleton.define_method(name, originals.fetch(name)) : singleton.remove_method(name)
    end
  end
end
