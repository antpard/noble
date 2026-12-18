require "application_system_test_case"

class WinePurchaseTest < ApplicationSystemTestCase
  test "mobile visitor can use the catalog filters without overflow" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit wines_path

    assert_selector "article a[aria-label='Bottle of Crianza de la Tierra']"
    find("summary[aria-label='Wine filters']").click
    assert_selector "form[aria-label='Search and filter wines'] select[name='type']"
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "mobile visitor can review the cart without horizontal overflow" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit wine_path(id: wines(:rioja))
    click_button "Add to cart"
    find("#cart_count").click

    assert_text "Nearly time to pour."
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "mobile visitor can start checkout without horizontal overflow" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit wine_path(id: wines(:rioja))
    click_button "Add to cart"
    find("#cart_count").click
    click_link "Continue to checkout"

    assert_text "Come back to the table"
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "checkout sign-in page links to account creation" do
    visit wine_path(id: wines(:rioja))
    click_button "Add to cart"
    find("#cart_count").click
    click_link "Continue to checkout"

    assert_text "Come back to the table"
    assert_link "Create an account", href: new_user_path
    click_link "Create an account"

    assert_selector "form[action='#{users_path}']"
    assert_selector "#user_name"
  end

  test "desktop checkout keeps the order summary visible" do
    page.driver.browser.manage.window.resize_to(1400, 1400)
    visit wine_path(id: wines(:rioja))
    click_button "Add to cart"
    find("#cart_count").click
    click_link "Continue to checkout"
    register_for_purchase

    assert_text "Almost at the table."
    assert_text "Payment is completed securely on Stripe."
    assert_equal "sticky", page.evaluate_script("getComputedStyle(document.querySelector('[data-checkout-summary]')).position")
  end

  test "mobile visitor can complete the purchase journey without horizontal overflow" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit wines_path
    click_link "Crianza de la Tierra"
    assert_text "In stock"
    click_button "Add to cart"
    find("#cart_count").click
    click_link "Continue to checkout"
    register_for_purchase
    assert_selector "form[action='#{checkout_path}']"
    assert_button "Continue to secure payment"
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "customer can look up their order on mobile" do
    user = register_customer
    order = Order.create!(
      reference: "NBL-MOBILE", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850, user:
    )
    order.items.create!(
      wine: wines(:rioja), name: wines(:rioja).name, producer: wines(:rioja).producer,
      quantity: 1, unit_price_cents: 1850, line_total_cents: 1850
    )

    page.driver.browser.manage.window.resize_to(390, 844)
    visit order_lookup_path
    fill_in "Order reference", with: "nbl-mobile"
    click_button "Find order"

    assert_text "Thank you for choosing well."
    assert_text "NBL-MOBILE"
    assert_text "Keep this reference"
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "customer sees an error for an unknown order reference" do
    register_customer
    visit order_lookup_path
    fill_in "Order reference", with: "NBL-NOTHERE"
    click_button "Find order"

    assert_selector "[data-order-lookup-error][role='alert']"
    assert_text "could not find"
  end

  test "mobile visitor can open the primary navigation" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit root_path

    assert_selector "[data-mobile-nav-target='toggle'][aria-expanded='false']"
    assert_selector "#primary-navigation.hidden", visible: :all

    find("[data-mobile-nav-target='toggle']").click

    assert_selector "[data-mobile-nav-target='toggle'][aria-expanded='true']"
    assert_selector "#primary-navigation:not(.hidden) a", text: "Shop wines"
  end

  test "a registered customer can reach the Stripe checkout form" do
    visit wine_path(id: wines(:rioja))
    click_button "Add to cart"
    find("#cart_count").click
    click_link "Continue to checkout"
    register_for_purchase
    assert_text "Payment is completed securely on Stripe."
    assert_selector "form[action='#{checkout_path}']"
  end

  test "Stripe confirms payment through a webhook exactly once" do
    order = begin_checkout_through_stub
    event = checkout_event(order, "evt_system_paid_#{order.id}", "checkout.session.completed", payment_status: "paid")

    Payments::ProcessWebhookEvent.call(event:)
    Payments::ProcessWebhookEvent.call(event:)
    visit order_confirmation_path(id: order.reference)

    assert_selector "[data-order-payment-status]", text: "Paid"
    assert_selector "[data-order-status]", text: "Received"
    assert_equal 2, wines(:rioja).reload.stock
    assert_equal 1, StripeWebhookEvent.where(stripe_event_id: event.id).count

    visit cart_path
    assert_text "Your cart is waiting."
  end

  test "an expired Stripe session keeps the cart and releases stock once" do
    order = begin_checkout_through_stub
    event = checkout_event(order, "evt_system_expired_#{order.id}", "checkout.session.expired", payment_status: "unpaid", session_status: "expired")

    Payments::ProcessWebhookEvent.call(event:)
    Payments::ProcessWebhookEvent.call(event:)
    visit order_confirmation_path(id: order.reference)

    assert_selector "[data-order-payment-status]", text: "Payment expired"
    assert_equal 3, wines(:rioja).reload.stock
    assert_equal 1, StripeWebhookEvent.where(stripe_event_id: event.id).count

    visit cart_path
    assert_selector "[data-cart-line]", count: 1
  end

  private

  def register_customer
    email = "system-customer-#{SecureRandom.hex(4)}@example.com"
    visit new_user_path
    fill_in "Name", with: "Mobile customer"
    fill_in "Email address", with: email
    fill_in "Password", with: "secret123"
    fill_in "Confirm password", with: "secret123"
    click_button "Create an account"
    assert_selector "a[href='#{account_path}']", text: "My account", visible: :all
    User.find_by!(email_address: email)
  end

  def begin_checkout_through_stub
    with_stripe_checkout_stub do
      visit wine_path(id: wines(:rioja))
      click_button "Add to cart"
      find("#cart_count").click
      click_link "Continue to checkout"
      register_for_purchase
      fill_in "Full name", with: "Ana García"
      fill_in "Email", with: "ana@example.com"
      fill_in "Phone", with: "+34 600 000 000"
      fill_in "Address", with: "Calle del Vino 7"
      fill_in "City", with: "Madrid"
      fill_in "Postal code", with: "28001"
      choose "Standard delivery"
      click_button "Continue to secure payment"

      assert_selector "[data-order-payment-status]", text: "Payment pending"
      reference = find("[data-order-reference] strong.text-lg").text
      Order.find_by!(reference:)
    end
  end

  def with_stripe_checkout_stub
    gateway = Object.new
    gateway.define_singleton_method(:create_checkout_session) do |order:|
      order.update!(stripe_checkout_session_id: "cs_system_#{order.id}")
      Payments::CheckoutSession.new(
        id: order.stripe_checkout_session_id, url: "/orders/#{order.reference}/confirmation",
        status: "open", payment_status: "unpaid"
      )
    end
    with_payment_gateway(gateway) { yield }
  end

  def checkout_event(order, event_id, event_type, payment_status:, session_status: "complete")
    normalized_type = event_type == "checkout.session.completed" ? :checkout_completed : :checkout_expired
    Payments::Event.new(
      id: event_id, type: normalized_type, resource_type: "checkout.session",
      resource_id: order.stripe_checkout_session_id, order_id: order.id.to_s,
      metadata_order_id: order.id.to_s, status: session_status, payment_status:,
      amount_cents: order.total_cents, currency: "eur", payment_intent_id: "pi_system_#{order.id}",
      refunded: nil, amount_refunded_cents: nil
    )
  end

  def register_for_purchase
    assert_link "Create an account", href: new_user_path
    visit new_user_path
    fill_in "Name", with: "Ana García"
    fill_in "Email address", with: "ana-#{SecureRandom.hex(4)}@example.com"
    fill_in "Password", with: "secret123"
    fill_in "Confirm password", with: "secret123"
    click_button "Create an account"
  end
end
