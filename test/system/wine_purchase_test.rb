require "application_system_test_case"

class WinePurchaseTest < ApplicationSystemTestCase
  test "mobile visitor can open the primary navigation" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit root_path

    assert_selector "[data-mobile-nav-toggle][aria-expanded='false']"
    assert_no_selector "#primary-navigation.is-open"

    find("[data-mobile-nav-toggle]").click

    assert_selector "[data-mobile-nav-toggle][aria-expanded='true']"
    assert_selector "#primary-navigation.is-open a", text: "Shop wines"
  end

  test "guest can purchase a wine through confirmation" do
    visit wine_path(wines(:rioja))
    click_button "Add to cart"
    click_link "Continue to checkout"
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
end
