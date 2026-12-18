require "test_helper"

class OrdersControllerTest < ActionDispatch::IntegrationTest
  test "order lookup requires an authenticated customer" do
    get order_lookup_path

    assert_redirected_to new_session_path
  end

  test "signed in customer can open the order lookup form" do
    sign_in_as(users(:one))

    get order_lookup_path

    assert_response :success
    assert_select "form[action='#{order_lookup_path}']"
    assert_select "main .card"
    assert_select "input[name='reference']"
  end

  test "customer can look up their own order by reference" do
    user = users(:one)
    order = Order.create!(
      reference: "NBL-LOOKUP", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850, user:
    )
    sign_in_as(user)

    get order_lookup_path, params: { reference: order.reference.downcase }

    assert_redirected_to order_confirmation_path(id: order.reference)
  end

  test "order lookup does not reveal another customer's order" do
    order = Order.create!(
      reference: "NBL-PRIVATE", name: "Luis García", email: "luis@example.com",
      phone: "+34 600 000 000", address: "Calle 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850, user: users(:two)
    )
    sign_in_as(users(:one))

    get order_lookup_path, params: { reference: order.reference }

    assert_response :unprocessable_entity
    assert_select "[data-order-lookup-error]", /could not find/
    assert_select "body", text: /Luis García/, count: 0
    assert_select "body", text: /luis@example.com/, count: 0
  end

  test "order lookup explains an unknown reference to the signed in customer" do
    sign_in_as(users(:one))
    get order_lookup_path, params: { reference: "NBL-NOTHERE" }

    assert_response :unprocessable_entity
    assert_select "[data-order-lookup-error]", /could not find/
  end

  test "order lookup explains an invalid reference format" do
    sign_in_as(users(:one))
    get order_lookup_path, params: { reference: "not-a-reference" }

    assert_response :unprocessable_entity
    assert_select "[data-order-lookup-error]", /reference like NBL-ABC123/
    assert_select "input[name='reference'][value='NOT-A-REFERENCE']"
    assert_select "form[aria-describedby='order-lookup-error']"
  end

  test "confirmation loads a persisted order by reference" do
    user = users(:one)
    order = Order.create!(
      reference: "NBL-ABC123", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850, user:
    )
    order.items.create!(
      wine: wines(:rioja), name: wines(:rioja).name, producer: wines(:rioja).producer,
      quantity: 1, unit_price_cents: 1850, line_total_cents: 1850
    )

    sign_in_as(user)
    get order_confirmation_path(id: order.reference)

    assert_response :success
    assert_select "[data-order-confirmation]"
    assert_select "h1", "Thank you for choosing well."
    assert_select "body", /NBL-ABC123/
    assert_select "[data-order-reference]", /Keep this reference/
    assert_select "body", /Standard delivery · 2–4 days/
    assert_select "body", /Subtotal/
    assert_select "body", /18.50 €/
    assert_select "[data-order-status]", /Received/
    assert_select "[data-order-status-message]", /preparing your order/
    assert_select "[data-order-status-timeline] li[aria-current='step']", /Received/
    assert_select "a[href='#{order_lookup_path}']", "Check your order later"
  end

  test "another customer cannot open an order confirmation" do
    order = Order.create!(
      reference: "NBL-PRIVATE", name: "Luis García", email: "luis@example.com",
      phone: "+34 600 000 000", address: "Calle 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850, user: users(:two)
    )
    sign_in_as(users(:one))

    get order_confirmation_path(id: order.reference)

    assert_response :not_found
    assert_no_match(/luis@example.com/, response.body)
  end

  test "payment return does not mark an unpaid order as paid" do
    user = users(:one)
    order = Order.create!(
      reference: "NBL-PENDING-RETURN", user:, name: user.name, email: user.email_address,
      phone: "+34 600 000 000", address: "Calle 7", city: "Madrid", postal_code: "28001",
      delivery_method: "standard", subtotal_cents: 1850, shipping_cents: 495, total_cents: 2345,
      status: "awaiting_payment", payment_status: "pending"
    )
    sign_in_as(user)

    get order_confirmation_path(id: order.reference)

    assert_response :success
    assert_equal "pending", order.reload.payment_status
    assert_select "[data-order-payment-status]", /Payment pending/
  end

  test "paid confirmation clears the cart only when it still matches the order" do
    post cart_items_path, params: { wine_id: wines(:rioja).id, quantity: 1 }
    user = users(:one)
    order = Order.create!(
      reference: "NBL-CLEAR-CART", user:, name: user.name, email: user.email_address,
      phone: "+34 600 000 000", address: "Calle 7", city: "Madrid", postal_code: "28001",
      delivery_method: "standard", subtotal_cents: 1850, shipping_cents: 495, total_cents: 2345
    )
    order.items.create!(wine: wines(:rioja), name: wines(:rioja).name, producer: wines(:rioja).producer,
                        quantity: 1, unit_price_cents: 1850, line_total_cents: 1850)
    sign_in_as(user)

    get order_confirmation_path(id: order.reference)

    assert_response :success
    assert_nil session["cart"]
  end

  test "paid confirmation preserves cart contents changed after checkout" do
    post cart_items_path, params: { wine_id: wines(:rioja).id, quantity: 2 }
    user = users(:one)
    order = Order.create!(
      reference: "NBL-KEEP-CART", user:, name: user.name, email: user.email_address,
      phone: "+34 600 000 000", address: "Calle 7", city: "Madrid", postal_code: "28001",
      delivery_method: "standard", subtotal_cents: 1850, shipping_cents: 495, total_cents: 2345
    )
    order.items.create!(wine: wines(:rioja), name: wines(:rioja).name, producer: wines(:rioja).producer,
                        quantity: 1, unit_price_cents: 1850, line_total_cents: 1850)
    sign_in_as(user)

    get order_confirmation_path(id: order.reference)

    assert_response :success
    assert_equal({ wines(:rioja).id.to_s => 2 }, session["cart"])
  end

  test "confirmation highlights the current simulated order status" do
    order = Order.create!(
      reference: "NBL-SHIPPED", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850,
      status: "shipped", user: users(:one)
    )

    sign_in_as(users(:one))
    get order_confirmation_path(id: order.reference)

    assert_response :success
    assert_select "[data-order-status]", /Shipped/
    assert_select "[data-order-status-timeline] li[aria-current='step']", /Shipped/
    assert_select "[data-order-status-timeline] li[aria-current='step']", count: 1
    assert_select "[data-order-status-message][role='status']", /on its way/
    assert_select "[data-order-status-message]", count: 1
  end

  test "missing confirmation redirects to order lookup with recovery guidance" do
    sign_in_as(users(:one))
    get order_confirmation_path(id: "NOBODY")

    assert_response :not_found
  end

  test "payment retry requires an authenticated customer" do
    order = failed_order_for(users(:one))

    post order_payment_attempt_path(id: order)

    assert_redirected_to new_session_path
    assert_equal "failed", order.reload.payment_status
    assert_equal 3, wines(:rioja).reload.stock
  end

  test "payment retry reserves stock and redirects the owner to Stripe" do
    user = users(:one)
    order = failed_order_for(user)
    sign_in_as(user)

    with_stripe_session do
      post order_payment_attempt_path(id: order)
    end

    assert_redirected_to "https://checkout.stripe.com/c/pay/cs_test_noble_123"
    assert_equal "pending", order.reload.payment_status
    assert_equal "awaiting_payment", order.status
    assert_equal 2, wines(:rioja).reload.stock
  end

  test "a customer cannot retry another customer's payment" do
    order = failed_order_for(users(:one))
    sign_in_as(users(:two))

    post order_payment_attempt_path(id: order)

    assert_response :not_found
    assert_equal "failed", order.reload.payment_status
    assert_equal 3, wines(:rioja).reload.stock
  end

  private

  def failed_order_for(user)
    order = Order.create!(
      reference: "NBL-RETRY-#{SecureRandom.hex(4).upcase}", user:, name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid", postal_code: "28001",
      delivery_method: "standard", subtotal_cents: 1850, shipping_cents: 495, total_cents: 2345,
      status: "cancelled", payment_status: "failed", stock_released_at: Time.current
    )
    wine = wines(:rioja)
    order.items.create!(wine:, name: wine.name, producer: wine.producer, quantity: 1,
                        unit_price_cents: 1850, line_total_cents: 1850)
    order
  end

  def with_stripe_session
    gateway = Object.new
    gateway.define_singleton_method(:create_checkout_session) do |order:|
      Payments::CheckoutSession.new(
        id: "cs_test_noble_123", url: "https://checkout.stripe.com/c/pay/cs_test_noble_123",
        status: "open", payment_status: "unpaid"
      )
    end
    with_payment_gateway(gateway) { yield }
  end
end
