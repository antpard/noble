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
end
