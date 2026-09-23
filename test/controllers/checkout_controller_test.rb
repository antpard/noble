require "test_helper"

class CheckoutControllerTest < ActionDispatch::IntegrationTest
  setup do
    post cart_items_path, params: { wine_id: wines(:rioja).id, quantity: 1 }
  end

  test "invalid checkout preserves form values and renders errors" do
    post checkout_path, params: { order: { name: "Ana", email: "bad" } }

    assert_response :unprocessable_entity
    assert_select "input[name='order[name]'][value='Ana']"
    assert_select "[data-checkout-error]"
  end

  test "valid checkout persists the order and clears cart" do
    assert_difference ["Order.count", "OrderItem.count"], 1 do
      post checkout_path, params: { order: valid_order_attributes }
    end

    order = Order.order(:created_at).last
    assert_equal order.reference, response.location.split("/").last(2).first
    assert_equal "Ana García", order.name
    assert_equal 1, order.items.first.quantity
    assert_equal wines(:rioja).price_cents, order.items.first.unit_price_cents
    assert_nil session["cart"]

    follow_redirect!
    assert_response :success
    assert_select "[data-order-confirmation]"
  end

  test "valid checkout redirects to confirmation" do
    post checkout_path, params: { order: valid_order_attributes }

    assert_response :redirect
    assert_match %r{/orders/.+/confirmation}, response.location
    follow_redirect!
    assert_response :success
    assert_select "[data-order-confirmation]"
  end

  private

  def valid_order_attributes
    {
      name: "Ana García", email: "ana@example.com", phone: "+34 600 000 000",
      address: "Calle del Vino 7", city: "Madrid", postal_code: "28001", delivery_method: "standard"
    }
  end
end
