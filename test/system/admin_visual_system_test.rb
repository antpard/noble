require "application_system_test_case"

class AdminVisualSystemTest < ApplicationSystemTestCase
  test "admin dashboard exposes shared visual shell on desktop" do
    sign_in_as_admin
    page.driver.browser.manage.window.resize_to(1400, 1000)

    visit admin_path

    assert_selector "body[data-theme='autumn']"
    assert_no_selector ".site-header"
    assert_no_selector ".site-footer"
    assert_equal true, page.evaluate_script("getComputedStyle(document.body).backgroundColor != 'rgb(248, 243, 235)'")
    assert_selector "[data-admin-shell]"
    assert_selector "[data-admin-shell]"
    assert_selector "[data-admin-shell] .btn"
    assert_selector "[data-admin-nav]"
    assert_selector "[data-admin-page-header] h1", count: 1
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
  end

  test "admin dashboard fits the mobile viewport and keeps focus visible" do
    sign_in_as_admin
    page.driver.browser.manage.window.resize_to(390, 844)

    visit admin_path
    page.execute_script("document.querySelector('[data-admin-nav] a').focus()")

    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
    assert_equal "solid", page.evaluate_script("getComputedStyle(document.querySelector('[data-admin-nav] a')).outlineStyle")
  end

  test "wine catalog keeps filters and bulk actions usable on mobile" do
    sign_in_as_admin
    page.driver.browser.manage.window.resize_to(390, 844)

    visit admin_wines_path

    assert_selector "[data-admin-page-header] h1", text: "Wine catalog"
    assert_selector "form.admin-filter-bar"
    assert_selector "[data-admin-bulk-panel]"
    assert_button "Apply to selected", disabled: true
    find("[data-admin-wine-selection-target='checkbox']", match: :first).check
    assert_button "Apply to selected", disabled: false
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
    assert_equal true, page.evaluate_script("getComputedStyle(document.body).backgroundColor != 'rgb(248, 243, 235)'")
    assert_equal true, page.evaluate_script("!['rgb(255, 255, 255)', 'rgb(255, 253, 249)'].includes(getComputedStyle(document.querySelector('[data-admin-wines] input.input')).backgroundColor)")
    assert_equal true, page.evaluate_script("Array.from(document.querySelectorAll('input, select, button')).every((element) => element.getBoundingClientRect().right <= window.innerWidth)")
  end

  test "orders and activity keep their controls usable on mobile" do
    sign_in_as_admin
    page.driver.browser.manage.window.resize_to(390, 844)

    visit admin_orders_path
    assert_selector "[data-admin-page-header] h1", text: "Orders"
    assert_selector "form.admin-filter-bar"
    assert_selector "[data-admin-list], [data-admin-empty-state]"
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")

    visit admin_audit_events_path
    assert_selector "[data-admin-page-header] h1", text: "Activity"
    assert_selector "form.admin-filter-bar"
    assert_selector "[data-admin-list], [data-admin-empty-state]"
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
  end

  test "admin pages fit a tablet viewport" do
    sign_in_as_admin
    page.driver.browser.manage.window.resize_to(768, 1024)

    [ admin_path, admin_wines_path, admin_orders_path, admin_audit_events_path ].each do |path|
      visit path
      assert_selector "[data-admin-page-header] h1", count: 1
      assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
    end
  end

  private

  def sign_in_as_admin
    visit new_session_path
    fill_in "Email address", with: "admin@example.com"
    fill_in "Password", with: "password"
    click_button "Sign in"
    assert_selector "a[href='#{admin_path}']", text: "Admin", visible: :all
  end
end
