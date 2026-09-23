require "application_system_test_case"

class WinePurchaseTest < ApplicationSystemTestCase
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
