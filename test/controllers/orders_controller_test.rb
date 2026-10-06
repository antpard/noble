require "test_helper"

class OrdersControllerTest < ActionDispatch::IntegrationTest
  test "order lookup renders a search form" do
    get order_lookup_path

    assert_response :success
    assert_select "form[action='#{order_lookup_path}']"
    assert_select "main .form-panel"
    assert_select "main form.checkout-form .input"
    assert_select "main form.checkout-form .button.button--primary"
    assert_select "input[name='reference']"
    assert_select "[data-order-reference-help]", /NBL-ABC123/
  end

  test "order lookup redirects to a confirmation by reference" do
    order = Order.create!(
      reference: "NBL-LOOKUP", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850
    )

    get order_lookup_path, params: { reference: order.reference.downcase }

    assert_redirected_to order_confirmation_path(order.reference)
  end

  test "order lookup explains an unknown reference" do
    get order_lookup_path, params: { reference: "NBL-NOTHERE" }

    assert_response :unprocessable_entity
    assert_select "[data-order-lookup-error]", /could not find/
  end

  test "order lookup explains an invalid reference format" do
    get order_lookup_path, params: { reference: "not-a-reference" }

    assert_response :unprocessable_entity
    assert_select "[data-order-lookup-error]", /reference like NBL-ABC123/
    assert_select "input[name='reference'][value='NOT-A-REFERENCE']"
    assert_select "form[aria-describedby='order-lookup-error']"
  end

  test "confirmation loads a persisted order by reference" do
    order = Order.create!(
      reference: "NBL-ABC123", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850
    )
    order.items.create!(
      wine: wines(:rioja), name: wines(:rioja).name, producer: wines(:rioja).producer,
      quantity: 1, unit_price_cents: 1850, line_total_cents: 1850
    )

    get order_confirmation_path(order.reference)

    assert_response :success
    assert_select "[data-order-confirmation]"
    assert_select "h1", /Order confirmed/
    assert_select "body", /NBL-ABC123/
    assert_select "[data-order-reference]", /Keep this reference/
    assert_select "body", /Standard delivery · 2–4 days/
    assert_select "body", /Subtotal/
    assert_select "body", /18.50 €/
    assert_select "[data-order-status]", /Received/
    assert_select ".confirmation__status-message", /preparing your order/
    assert_select "[data-order-status-timeline] li.is-current", /Received/
    assert_select "a[href='#{order_lookup_path}']", "Find another order"
    assert_select "[data-order-follow-up] a[href='#{order_lookup_path}']", "Check your order later"
  end

  test "confirmation highlights the current simulated order status" do
    order = Order.create!(
      reference: "NBL-SHIPPED", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850,
      status: "shipped"
    )

    get order_confirmation_path(order.reference)

    assert_response :success
    assert_select "[data-order-status]", /Shipped/
    assert_select ".confirmation__mark[aria-hidden='true']"
    assert_select "[data-order-status-timeline] li.is-current", /Shipped/
    assert_select "[data-order-status-timeline] li.is-current", count: 1
    assert_select "[data-order-status-message][role='status']", /on its way/
    assert_select ".confirmation__status-message", count: 1
  end

  test "missing confirmation redirects to order lookup with recovery guidance" do
    get order_confirmation_path("NOBODY")

    assert_redirected_to order_lookup_path
    follow_redirect!
    assert_select "[role='alert']", /could not find that order/
  end

  test "payment retry requires an authenticated customer" do
    order = failed_order_for(users(:one))

    post order_payment_attempt_path(order)

    assert_redirected_to new_session_path
    assert_equal "failed", order.reload.payment_status
    assert_equal 3, wines(:rioja).reload.stock
  end

  test "payment retry reserves stock and redirects the owner to Stripe" do
    user = users(:one)
    order = failed_order_for(user)
    sign_in_as(user)

    with_stripe_session do
      post order_payment_attempt_path(order)
    end

    assert_redirected_to "https://checkout.stripe.com/c/pay/cs_test_noble_123"
    assert_equal "pending", order.reload.payment_status
    assert_equal "awaiting_payment", order.status
    assert_equal 2, wines(:rioja).reload.stock
  end

  test "a customer cannot retry another customer's payment" do
    order = failed_order_for(users(:one))
    sign_in_as(users(:two))

    post order_payment_attempt_path(order)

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
    singleton = StripeCheckoutSession.singleton_class
    original = singleton.instance_method(:create)
    singleton.define_method(:create) { |order:| Struct.new(:url).new("https://checkout.stripe.com/c/pay/cs_test_noble_123") }
    yield
  ensure
    singleton.define_method(:create, original)
  end
end
