require "test_helper"

class CartTest < ActiveSupport::TestCase
  test "adding a wine accumulates quantity without exceeding stock" do
    cart = Cart.new({})

    cart.add(wines(:rioja), 2)
    cart.add(wines(:rioja), 99)

    assert_equal 3, cart.items.first.quantity
  end

  test "invalid quantities normalize to one and stale lines are ignored" do
    state = { "cart" => { wines(:rioja).id.to_s => 1, "999999" => 4 } }
    cart = Cart.new(state)

    cart.update(wines(:rioja), -5)

    assert_equal 1, cart.items.length
    assert_equal 1, cart.items.first.quantity
  end

  test "subtotal and removal reflect the current items" do
    cart = Cart.new({})
    cart.add(wines(:rioja), 2)

    assert_equal 3700, cart.subtotal_cents
    cart.remove(wines(:rioja))
    assert_predicate cart, :empty?
  end
end
