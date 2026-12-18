require "application_system_test_case"

class AccountSettingsTest < ApplicationSystemTestCase
  setup do
    page.driver.browser.manage.window.resize_to(390, 844)
    sign_in_as_fixture_user
  end

  test "account forms fit the mobile viewport" do
    visit edit_account_path
    assert_mobile_form_fits

    visit edit_account_password_path
    assert_mobile_form_fits
  end

  test "session management fits the mobile viewport" do
    visit account_sessions_path

    assert_selector "h1", text: "Active sessions"
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
    assert_equal true, page.evaluate_script("Array.from(document.querySelectorAll('button, a')).every((element) => element.getBoundingClientRect().right <= window.innerWidth)")
  end

  private

  def sign_in_as_fixture_user
    visit new_user_path
    fill_in "Name", with: "Mobile customer"
    fill_in "Email address", with: "mobile-#{SecureRandom.hex(4)}@example.com"
    fill_in "Password", with: "secret123"
    fill_in "Confirm password", with: "secret123"
    click_button "Create an account"
    assert_selector "a[href='#{account_path}']", text: "My account", visible: :all
    find("[data-mobile-nav-target='toggle']").click
    click_link "My account"
  end

  def assert_mobile_form_fits
    assert_selector "form"
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
    assert_equal true, page.evaluate_script("document.querySelector('form').getBoundingClientRect().right <= window.innerWidth")
    assert_equal true, page.evaluate_script("Array.from(document.querySelectorAll('input, select, textarea, button')).every((element) => element.getBoundingClientRect().right <= window.innerWidth)")
  end
end
