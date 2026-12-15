require "test_helper"

class CheckoutControllerTest < ActionDispatch::IntegrationTest
  setup do
    post cart_items_path, params: { wine_id: wines(:rioja).id, quantity: 1 }
    @user = User.create!(name: "Ana", email_address: "ana@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(@user)
  end

  test "anonymous visitors must sign in before checkout" do
    sign_out

    get checkout_path

    assert_redirected_to new_session_path
    assert_equal checkout_url, session[:return_to_after_authenticating]
  end

  test "checkout view records a funnel event" do
    assert_difference -> { FunnelEvent.where(event_name: "checkout_viewed").count }, 1 do
      get checkout_path
    end

    assert_response :success
    assert_select "form[action='#{checkout_path}'][data-turbo='false']"
    assert_select "[aria-label='Checkout progress'] [aria-current='step']", count: 1
    assert_select "main", /Payment is completed securely on Stripe/
  end

  test "invalid checkout preserves form values and renders errors" do
    post checkout_path, params: { order: { name: "Ana", email: "bad" } }

    assert_response :unprocessable_entity
    assert_select "input[name='order[name]'][value='Ana']"
    assert_select "[data-checkout-error]#checkout-errors"
    assert_select "form[aria-describedby='checkout-errors']"
  end

  test "checkout shows a clear selection summary" do
    get checkout_path

    assert_response :success
    assert_select "[data-checkout-summary] [data-checkout-line]", count: 1
    assert_select "[data-checkout-line]", /1 × Crianza de la Tierra/
    assert_select "[data-checkout-total]", /18.50 €/
  end

  test "checkout preloads saved customer details" do
    @user.update!(phone: "+34 600 000 000")

    get checkout_path

    assert_select "input[name='order[name]'][value='Ana']"
    assert_select "input[name='order[email]'][value='ana@example.com']"
    assert_select "input[name='order[phone]'][value='+34 600 000 000']"
  end

  test "valid checkout persists a pending order and preserves the cart" do
    with_stripe_session do
      assert_difference [ "Order.count", "OrderItem.count" ], 1 do
        post checkout_path, params: { order: valid_order_attributes }
      end
    end

    order = Order.order(:created_at).last
    assert_redirected_to "https://checkout.stripe.com/c/pay/cs_test_noble_123"
    assert_equal "Ana García", order.name
    assert_equal 1, order.items.first.quantity
    assert_equal wines(:rioja).price_cents, order.items.first.unit_price_cents
    assert_equal Current.user, order.user
    assert_equal "pending", order.payment_status
    assert_equal "awaiting_payment", order.status
    assert_equal 2345, order.total_cents
    assert_equal 1, session["cart"][wines(:rioja).id.to_s]
    assert_equal 0, FunnelEvent.where(event_name: "order_completed").count
  end

  test "valid checkout associates the order with the signed in user" do
    user = User.create!(name: "Buyer", email_address: "buyer-checkout@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)
    with_stripe_session do
      post checkout_path, params: { order: valid_order_attributes.merge(email: "buyer-checkout@example.com") }
    end

    assert_response :redirect
    assert_equal user, Order.order(:created_at).last.user
  end

  test "valid checkout saves customer details for the next purchase" do
    with_stripe_session do
      post checkout_path, params: { order: valid_order_attributes.merge(name: "Lucía", email: "lucia@example.com", phone: "+34 600 000 111") }
    end

    assert_response :redirect
    assert_equal "Lucía", @user.reload.name
    assert_equal "lucia@example.com", @user.email_address
    assert_equal "+34 600 000 111", @user.phone
  end

  test "Stripe session failure releases reserved stock and preserves the cart" do
    with_payment_gateway_create(->(_order) { raise Payments::Gateway::Error, "payment provider unavailable" }) do
      post checkout_path, params: { order: valid_order_attributes }
    end

    order = Order.order(:created_at).last
    assert_response :unprocessable_entity
    assert_equal "failed", order.payment_status
    assert_equal "cancelled", order.status
    assert_equal 3, wines(:rioja).reload.stock
    assert_equal 1, session["cart"][wines(:rioja).id.to_s]
    assert_select "[data-checkout-error]", /cart is still available/
  end

  test "checkout rejects delivery outside Península and Baleares" do
    assert_no_difference "Order.count" do
      post checkout_path, params: { order: valid_order_attributes.merge(postal_code: "35001") }
    end

    assert_response :unprocessable_entity
    assert_select "[data-checkout-error]", /outside our coverage/
    assert_equal 3, wines(:rioja).reload.stock
  end

  test "invalid checkout does not change saved customer details" do
    post checkout_path, params: { order: valid_order_attributes.merge(name: "Lucía", email: "not-an-email", phone: "+34 600 000 111") }

    assert_response :unprocessable_entity
    assert_equal "Ana", @user.reload.name
    assert_equal "ana@example.com", @user.email_address
    assert_nil @user.phone
  end

  test "valid checkout decrements the purchased wine stock" do
    with_stripe_session { post checkout_path, params: { order: valid_order_attributes } }

    assert_redirected_to "https://checkout.stripe.com/c/pay/cs_test_noble_123"
    assert_equal 2, wines(:rioja).reload.stock
  end

  test "checkout rejects a cart when stock changed and preserves it" do
    wines(:rioja).update!(stock: 0)

    assert_no_difference "Order.count" do
      post checkout_path, params: { order: valid_order_attributes }
    end

    assert_response :unprocessable_entity
    assert_select "[data-checkout-error]", /no longer available/
    assert_select "[data-checkout-error] a[href='#{cart_path}']", "Review your cart"
    assert_equal 1, session["cart"][wines(:rioja).id.to_s]
  end

  test "checkout returns to the cart when a saved wine is no longer available" do
    wines(:rioja).update!(stock: 0)

    get checkout_path

    assert_redirected_to cart_path
  end

  test "valid checkout redirects to the hosted payment page" do
    with_stripe_session { post checkout_path, params: { order: valid_order_attributes } }

    assert_response :redirect
    assert_equal "https://checkout.stripe.com/c/pay/cs_test_noble_123", response.location
  end

  private

  def valid_order_attributes
    {
      name: "Ana García", email: "ana@example.com", phone: "+34 600 000 000",
      address: "Calle del Vino 7", city: "Madrid", postal_code: "28001", delivery_method: "standard"
    }
  end

  def with_stripe_session(payment_session = Payments::CheckoutSession.new(
    id: "cs_test_noble_123", url: "https://checkout.stripe.com/c/pay/cs_test_noble_123", status: "open", payment_status: "unpaid"
  ))
    with_payment_gateway_create(->(_order) { payment_session }) { yield }
  end

  def with_payment_gateway_create(implementation)
    gateway = Object.new
    gateway.define_singleton_method(:create_checkout_session) { |order:| implementation.call(order) }
    with_payment_gateway(gateway) { yield }
  end
end
