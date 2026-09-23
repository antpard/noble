require "test_helper"

class OrderItemTest < ActiveSupport::TestCase
  test "rejects non-positive quantities and negative money values" do
    item = OrderItem.new(quantity: 0, unit_price_cents: -1, line_total_cents: -1)

    assert_not item.valid?
    assert_includes item.errors[:quantity], "must be greater than 0"
    assert_includes item.errors[:unit_price_cents], "must be greater than or equal to 0"
    assert_includes item.errors[:line_total_cents], "must be greater than or equal to 0"
  end
end
