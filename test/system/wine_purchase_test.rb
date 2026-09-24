require "application_system_test_case"

class WinePurchaseTest < ApplicationSystemTestCase
  test "mobile visitor can use the catalog filters without overflow" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit wines_path

    assert_selector "[data-wine-card] a.wine-card__cta", text: "View bottle"
    assert_equal 1, page.evaluate_script("getComputedStyle(document.querySelector('.filter-bar')).gridTemplateColumns.split(' ').length")
    assert_selector "form[aria-label='Filter wines'] select[aria-label='Wine type']"
    assert_selector "[data-catalog-results] a", text: "Clear filters", count: 0
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "mobile visitor can review the cart without horizontal overflow" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit wine_path(wines(:rioja))
    click_button "Add to cart"

    assert_text "Nearly time to pour."
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "mobile visitor can start checkout without horizontal overflow" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit wine_path(wines(:rioja))
    click_button "Add to cart"
    click_link "Continue to checkout"

    assert_text "Sign in"
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "desktop checkout keeps the order summary visible" do
    page.driver.browser.manage.window.resize_to(1400, 1400)
    visit wine_path(wines(:rioja))
    click_button "Add to cart"
    click_link "Continue to checkout"
    register_for_purchase

    assert_text "Almost at the table."
    assert_equal "sticky", page.evaluate_script("getComputedStyle(document.querySelector('[data-checkout-summary]')).position")
  end

  test "mobile visitor can complete the purchase journey without horizontal overflow" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit wines_path
    click_link "Crianza de la Tierra"
    assert_text "In stock"
    click_button "Add to cart"
    click_link "Continue to checkout"
    register_for_purchase
    fill_in "Full name", with: "Ana García"
    fill_in "Email", with: "ana@example.com"
    fill_in "Phone", with: "+34 600 000 000"
    fill_in "Address", with: "Calle del Vino 7"
    fill_in "City", with: "Madrid"
    fill_in "Postal code", with: "28001"
    choose "Standard delivery"
    click_button "Confirm order"

    assert_text "Order confirmed."
    assert_selector "[data-order-status-timeline] li.is-current", text: "Received"
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "guest can look up an order on mobile" do
    order = Order.create!(
      reference: "NBL-MOBILE", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850
    )
    order.items.create!(
      wine: wines(:rioja), name: wines(:rioja).name, producer: wines(:rioja).producer,
      quantity: 1, unit_price_cents: 1850, line_total_cents: 1850
    )

    page.driver.browser.manage.window.resize_to(390, 844)
    visit order_lookup_path
    fill_in "Order reference", with: "nbl-mobile"
    click_button "Find order"

    assert_text "Order confirmed."
    assert_text "NBL-MOBILE"
    assert_text "Keep this reference"
    assert_equal page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth"), true
  end

  test "guest sees an error for an unknown order reference" do
    visit order_lookup_path
    fill_in "Order reference", with: "NBL-NOTHERE"
    click_button "Find order"

    assert_selector "[data-order-lookup-error][role='alert']"
    assert_text "could not find"
  end

  test "mobile visitor can open the primary navigation" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit root_path

    assert_selector "[data-mobile-nav-toggle][aria-expanded='false']"
    assert_no_selector "#primary-navigation.is-open"

    find("[data-mobile-nav-toggle]").click

    assert_selector "[data-mobile-nav-toggle][aria-expanded='true']"
    assert_selector "#primary-navigation.is-open a", text: "Shop wines"
  end

  test "a registered customer can purchase a wine through confirmation" do
    visit wine_path(wines(:rioja))
    click_button "Add to cart"
    click_link "Continue to checkout"
    register_for_purchase
    fill_in "Full name", with: "Ana García"
    fill_in "Email", with: "ana@example.com"
    fill_in "Phone", with: "+34 600 000 000"
    fill_in "Address", with: "Calle del Vino 7"
    fill_in "City", with: "Madrid"
    fill_in "Postal code", with: "28001"
    choose "Standard delivery"
    click_button "Confirm order"

    assert_text "Order confirmed."
    assert_text "Ana García"
  end

  private

  def register_for_purchase
    click_link "Create an account"
    fill_in "Name", with: "Ana García"
    fill_in "Email address", with: "ana-#{SecureRandom.hex(4)}@example.com"
    fill_in "Password", with: "secret123"
    fill_in "Confirm password", with: "secret123"
    click_button "Create account"
  end
end
