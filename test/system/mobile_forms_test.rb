require "application_system_test_case"

class MobileFormsTest < ApplicationSystemTestCase
  setup do
    page.driver.browser.manage.window.resize_to(390, 844)
  end

  test "authentication forms fit the mobile viewport" do
    visit new_session_path
    assert_mobile_form_fits

    visit new_user_path
    assert_mobile_form_fits
    assert_equal 1, page.evaluate_script("getComputedStyle(document.querySelector('form .grid')).gridTemplateColumns.split(' ').length")
  end

  test "password recovery forms fit the mobile viewport" do
    visit new_password_path
    assert_mobile_form_fits

    user = users(:one)
    visit edit_password_path(token: user.password_reset_token)
    assert_mobile_form_fits
  end

  private

  def assert_mobile_form_fits
    assert_selector "form"
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
    assert_equal true, page.evaluate_script("document.querySelector('form').getBoundingClientRect().right <= window.innerWidth")
    assert_equal true, page.evaluate_script("Array.from(document.querySelectorAll('input, select, textarea, button')).every((element) => element.getBoundingClientRect().right <= window.innerWidth)")
  end
end
