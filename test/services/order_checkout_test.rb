require "test_helper"

class OrderCheckoutTest < ActiveSupport::TestCase
  test "creates a pending order with server calculated totals and reserved stock" do
    with_delivery_prices(standard: "495", express: "995") do
      wine = wines(:rioja)
      starting_stock = wine.stock

      order = OrderCheckout.call!(
        user: users(:one),
        attributes: checkout_attributes,
        cart_state: { wine.id.to_s => "2" }
      )

      assert_equal users(:one), order.user
      assert_equal "awaiting_payment", order.status
      assert_equal "pending", order.payment_status
      assert_equal 3700, order.subtotal_cents
      assert_equal 495, order.shipping_cents
      assert_equal 4195, order.total_cents
      assert_equal starting_stock - 2, wine.reload.stock
      assert_equal [ [ wine.name, wine.producer, 2, 1850, 3700 ] ], order.items.map { |item|
        [ item.name, item.producer, item.quantity, item.unit_price_cents, item.line_total_cents ]
      }
    end
  end

  test "uses the configured express delivery amount" do
    with_delivery_prices(standard: "495", express: "995") do
      wine = wines(:rioja)
      order = OrderCheckout.call!(
        user: users(:one),
        attributes: checkout_attributes.merge("delivery_method" => "express"),
        cart_state: { wine.id.to_s => "1" }
      )

      assert_equal 995, order.shipping_cents
      assert_equal 2845, order.total_cents
    end
  end

  test "fails closed when a delivery price is not configured" do
    with_delivery_prices(standard: nil, express: "995") do
      wine = wines(:rioja)

      assert_raises(OrderCheckout::ConfigurationError) do
        OrderCheckout.call!(user: users(:one), attributes: checkout_attributes, cart_state: { wine.id.to_s => "1" })
      end

      assert_equal 3, wine.reload.stock
      assert_empty Order.all
    end
  end

  test "rejects delivery outside mainland and Balearic coverage without reserving stock" do
    with_delivery_prices(standard: "495", express: "995") do
      wine = wines(:rioja)

      assert_raises(OrderCheckout::Unavailable) do
        OrderCheckout.call!(
          user: users(:one),
          attributes: checkout_attributes.merge("postal_code" => "35001"),
          cart_state: { wine.id.to_s => "1" }
        )
      end

      assert_equal 3, wine.reload.stock
      assert_empty Order.all
    end
  end

  test "retries a failed payment on the same order and preserves its line snapshots" do
    with_delivery_prices(standard: "495", express: "995") do
      wine = wines(:rioja)
      order = OrderCheckout.call!(
        user: users(:one), attributes: checkout_attributes, cart_state: { wine.id.to_s => "1" }
      )
      order.fail_payment!
      original_id = order.id
      original_reference = order.reference
      original_item_attributes = order.items.first.attributes.slice("name", "producer", "quantity", "unit_price_cents", "line_total_cents")

      retried_order = OrderCheckout.retry!(order: order)

      assert_equal original_id, retried_order.id
      assert_equal original_reference, retried_order.reference
      assert_equal "pending", retried_order.payment_status
      assert_equal "awaiting_payment", retried_order.status
      assert_equal original_item_attributes, retried_order.items.first.attributes.slice("name", "producer", "quantity", "unit_price_cents", "line_total_cents")
      assert_equal 2, wine.reload.stock
    end
  end

  test "rejects a retry when reserved quantity is no longer available" do
    with_delivery_prices(standard: "495", express: "995") do
      wine = wines(:rioja)
      order = OrderCheckout.call!(
        user: users(:one), attributes: checkout_attributes, cart_state: { wine.id.to_s => "2" }
      )
      order.expire_payment!
      wine.update!(stock: 1)

      assert_raises(OrderCheckout::Unavailable) { OrderCheckout.retry!(order:) }
      assert_equal "expired", order.reload.payment_status
      assert_equal "cancelled", order.status
      assert_equal 1, wine.reload.stock
    end
  end

  private

  def checkout_attributes
    {
      "name" => "Ana García", "email" => "ana@example.com", "phone" => "+34 600 000 000",
      "address" => "Calle del Vino 7", "city" => "Madrid", "postal_code" => "28001",
      "delivery_method" => "standard"
    }
  end

  def with_delivery_prices(standard:, express:)
    old_standard = ENV["NOBLE_STANDARD_DELIVERY_CENTS"]
    old_express = ENV["NOBLE_EXPRESS_DELIVERY_CENTS"]
    old_reservation = ENV["NOBLE_CHECKOUT_RESERVATION_MINUTES"]
    ENV["NOBLE_STANDARD_DELIVERY_CENTS"] = standard
    ENV["NOBLE_EXPRESS_DELIVERY_CENTS"] = express
    ENV["NOBLE_CHECKOUT_RESERVATION_MINUTES"] = "30"
    yield
  ensure
    ENV["NOBLE_STANDARD_DELIVERY_CENTS"] = old_standard
    ENV["NOBLE_EXPRESS_DELIVERY_CENTS"] = old_express
    ENV["NOBLE_CHECKOUT_RESERVATION_MINUTES"] = old_reservation
  end
end
