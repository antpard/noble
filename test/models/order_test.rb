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
end
