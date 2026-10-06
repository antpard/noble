require "test_helper"

class OrderTest < ActiveSupport::TestCase
  test "requires contact and delivery fields" do
    order = Order.new

    assert_not order.valid?
    assert_includes order.errors[:email], "can't be blank"
    assert_includes order.errors[:delivery_method], "can't be blank"
  end

  test "rejects an invalid email" do
    order = Order.new(email: "not-an-email")

    assert_not order.valid?
    assert_includes order.errors[:email], "is invalid"
  end

  test "starts with a received status" do
    order = Order.create!(
      reference: "NBL-STATUS", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850
    )

    assert_equal "received", order.status
    assert_equal "Received", order.status_label
    assert_equal "We’ll begin preparing your order shortly.", order.status_message
  end

  test "describes the next step for each simulated status" do
    order = Order.new(status: "shipped")

    assert_equal "Your order is on its way.", order.status_message
  end

  test "advances a simulated order through its lifecycle" do
    order = Order.create!(
      reference: "NBL-ADVANCE", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850
    )

    assert_equal "preparing", order.advance!.status
    assert_equal "shipped", order.advance!.status
    assert_equal "shipped", order.advance!.status
  end

  test "advance_to only permits the next order status" do
    order = Order.create!(
      reference: "NBL-TRANSITION", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850
    )

    assert_raises(ArgumentError) { order.advance_to!("shipped") }
    assert_equal "received", order.reload.status
    assert_same order, order.advance_to!("preparing")
    assert_equal "preparing", order.reload.status
    assert_raises(ArgumentError) { order.advance_to!("received") }
    assert_equal "preparing", order.reload.status
  end

  test "pending orders cannot enter fulfilment before payment" do
    order = Order.create!(
      reference: "NBL-PENDING", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850,
      shipping_cents: 495, total_cents: 2345, payment_status: "pending", status: "awaiting_payment"
    )

    assert_raises(ArgumentError) { order.advance_to!("preparing") }
    assert_equal "awaiting_payment", order.reload.status
  end

  test "rejects an order total that does not equal subtotal plus shipping" do
    order = Order.new(
      reference: "NBL-WRONG-TOTAL", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850,
      shipping_cents: 495, total_cents: 2344
    )

    assert_not order.valid?
    assert_includes order.errors[:total_cents], "must equal the subtotal plus delivery"
  end

  test "marking a pending order paid enables fulfilment exactly once" do
    order = Order.create!(
      reference: "NBL-PAID", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850,
      shipping_cents: 495, total_cents: 2345, payment_status: "pending", status: "awaiting_payment"
    )

    order.mark_paid!
    paid_at = order.paid_at
    order.mark_paid!

    assert_equal "paid", order.reload.payment_status
    assert_equal "received", order.status
    assert_equal paid_at, order.paid_at
    assert_equal "preparing", order.advance_to!("preparing").status
  end

  test "failed payment releases reserved stock exactly once" do
    order = Order.create!(
      reference: "NBL-FAILED", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850,
      shipping_cents: 495, total_cents: 2345, payment_status: "pending", status: "awaiting_payment"
    )
    wine = wines(:rioja)
    order.items.create!(wine:, name: wine.name, producer: wine.producer, quantity: 1,
                        unit_price_cents: 1850, line_total_cents: 1850)
    wine.update!(stock: wine.stock - 1)

    order.fail_payment!
    order.fail_payment!

    assert_equal "failed", order.reload.payment_status
    assert_equal "cancelled", order.status
    assert_equal 3, wine.reload.stock
    assert order.stock_released_at
  end

  test "a delayed expiry cannot change an order that has already been paid" do
    order = Order.create!(
      reference: "NBL-PAID-EXPIRY", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850,
      shipping_cents: 495, total_cents: 2345, payment_status: "pending", status: "awaiting_payment"
    )
    order.mark_paid!

    expiry_result = begin
      order.expire_payment!
    rescue ArgumentError
      nil
    end

    assert_same order, expiry_result
    assert_equal "paid", order.reload.payment_status
    assert_equal "received", order.status
  end
end
