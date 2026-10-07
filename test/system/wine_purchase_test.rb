require "application_system_test_case"

class WinePurchaseTest < ApplicationSystemTestCase
  test "mobile visitor can use the catalog filters without overflow" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit wines_path

    assert_selector ".card a[aria-label='View Crianza de la Tierra']"
    find("summary[aria-label='Wine filters']").click
    assert_selector "form[aria-label='Search and filter wines'] select[name='type']"
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "mobile visitor can review the cart without horizontal overflow" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit wine_path(wines(:rioja))
    click_button "Add to cart"
    find("#cart_count").click

    assert_text "Nearly time to pour."
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "mobile visitor can start checkout without horizontal overflow" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit wine_path(wines(:rioja))
    click_button "Add to cart"
    find("#cart_count").click
    click_link "Continue to checkout"

    assert_text "Come back to the table"
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "desktop checkout keeps the order summary visible" do
    page.driver.browser.manage.window.resize_to(1400, 1400)
    visit wine_path(wines(:rioja))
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
    visit wine_path(wines(:rioja))
    click_button "Add to cart"
    find("#cart_count").click
    click_link "Continue to checkout"
    register_for_purchase
    assert_text "Payment is completed securely on Stripe."
    assert_selector "form[action='#{checkout_path}']"
  end

  private

  def register_customer
    email = "system-customer-#{SecureRandom.hex(4)}@example.com"
    visit new_user_path
    fill_in "Name", with: "Mobile customer"
    fill_in "Email address", with: email
    fill_in "Password", with: "secret123"
    fill_in "Confirm password", with: "secret123"
    click_button "Create account"
    assert_selector "a[href='#{account_path}']", text: "My account", visible: :all
    User.find_by!(email_address: email)
  end

  def register_for_purchase
    click_link "Create an account"
    fill_in "Name", with: "Ana García"
    fill_in "Email address", with: "ana-#{SecureRandom.hex(4)}@example.com"
    fill_in "Password", with: "secret123"
    fill_in "Confirm password", with: "secret123"
    click_button "Create account"
  end
end
