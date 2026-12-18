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
    assert_selector "form[data-admin-filter-card]"
    assert_selector "[data-admin-bulk-panel]"
    assert_button "Apply to selected", disabled: true
    find("[data-admin-wine-selection-target='checkbox']", match: :first).check
    assert_button "Apply to selected", disabled: false
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
    assert_equal true, page.evaluate_script("getComputedStyle(document.body).backgroundColor != 'rgb(248, 243, 235)'")
    assert_equal true, page.evaluate_script("!['rgb(255, 255, 255)', 'rgb(255, 253, 249)'].includes(getComputedStyle(document.querySelector('[data-admin-wines] input.input')).backgroundColor)")
    assert_equal true, page.evaluate_script("Array.from(document.querySelectorAll('input, select, button')).every((element) => element.getBoundingClientRect().right <= window.innerWidth)")
  end

  test "admin can open and save a wine edit form from the Turbo results frame" do
    sign_in_as_admin
    wine = wines(:rioja)

    visit admin_wines_path
    within find("[data-admin-wine-row]", text: wine.name) do
      click_link "Edit"
    end

    assert_current_path edit_admin_wine_path(id: wine.id)
    fill_in "Producer", with: "Updated Noble Cellars"
    click_button "Update wine"

    assert_current_path admin_wines_path
    assert_text "Wine updated."
    assert_equal "Updated Noble Cellars", wine.reload.producer
  end

  test "order links leave the results frame to show the complete order detail" do
    sign_in_as_admin
    order = Order.create!(reference: "NBL-FRAME-LINK", name: "Ana García", email: "ana-frame@example.com", phone: "+34 600 000 000", address: "Calle 7", city: "Madrid", postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850)

    visit admin_orders_path
    find("[data-admin-order-row]").click_link order.reference

    assert_current_path admin_order_path(id: order.id)
    assert_selector "[data-admin-order-detail]"
    assert_selector "[data-admin-page-header] h1", text: order.reference
  end

  test "order filters advance the URL while replacing only the result frame" do
    sign_in_as_admin
    order = Order.create!(reference: "NBL-FRAME-FILTER", name: "Searchable Order", email: "frame-filter@example.com", phone: "+34 600 000 000", address: "Calle 7", city: "Madrid", postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850)

    visit admin_orders_path
    fill_in "Search orders", with: order.reference
    click_button "Filter"

    assert_current_path /admin\/orders\?q=NBL-FRAME-FILTER/
    assert_selector "turbo-frame#admin-orders-results [data-admin-order-row]", count: 1
    assert_text order.reference
  end

  test "orders and activity keep their controls usable on mobile" do
    sign_in_as_admin
    page.driver.browser.manage.window.resize_to(390, 844)

    visit admin_orders_path
    assert_selector "[data-admin-page-header] h1", text: "Orders"
    assert_selector "form[data-admin-filter-card]"
    assert_selector "[data-admin-list], [data-admin-empty-state]"
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")

    visit admin_audit_events_path
    assert_selector "[data-admin-page-header] h1", text: "Activity"
    assert_selector "form[data-admin-filter-card]"
    assert_selector "[data-admin-list], [data-admin-empty-state]"
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
  end

  test "order and activity filters use the daisyUI calendar and submit ISO dates" do
    sign_in_as_admin
    visit admin_orders_path

    assert_selector "calendar-date.cally", count: 2, visible: :all
    picker = find("[data-admin-date-picker]", match: :first)
    assert_selector "[data-admin-date-picker] select.select-bordered[aria-label='Month']", count: 2, visible: :all
    assert_selector "[data-admin-date-picker] select.select-bordered[aria-label='Year']", count: 2, visible: :all
    picker.find("summary").click
    assert_selector "calendar-date.cally", visible: true
    picker.execute_script("const month = this.querySelector('[aria-label=Month]'); month.value = '1'; month.dispatchEvent(new Event('change', { bubbles: true })); const year = this.querySelector('[aria-label=Year]'); year.value = '2020'; year.dispatchEvent(new Event('change', { bubbles: true }))")
    assert_equal true, picker.evaluate_script("this.querySelector('details').open")
    assert_equal "2020-01-01", picker.find("calendar-date", visible: :all).evaluate_script("this.focusedDate")
    picker.find("calendar-date", visible: :all).execute_script("this.value = '2020-01-06'; this.dispatchEvent(new Event('change'))")
    assert_equal true, picker.evaluate_script("!!window.Stimulus.getControllerForElementAndIdentifier(this, 'admin-date-picker')")
    assert_equal "2020-01-06", picker.find("input[type='hidden'][name='from']", visible: :all).value
    assert_equal "2020-01-06", picker.find("summary").text
    assert_equal true, picker.find("select[aria-label='Month']", visible: :all).evaluate_script("getComputedStyle(this).borderStyle != 'none'")
    assert_equal "2020-01-06", page.evaluate_script("new FormData(document.querySelector('form[data-admin-filter-card]')).get('from')")
    click_button "Filter"
    assert_current_path /from=2020-01-06/

    visit admin_audit_events_path
    assert_selector "calendar-date.cally", count: 2, visible: :all
  end

  test "admin pages share the shell and fit mobile tablet and desktop viewports" do
    sign_in_as_admin
    order = Order.create!(reference: "NBL-VISUAL", name: "Ada Lovelace", email: "ada@example.com", phone: "+34 600 000 001", address: "Calle 8", city: "Madrid", postal_code: "28002", delivery_method: "standard", subtotal_cents: 1850)
    paths = [ admin_path, admin_wines_path, admin_orders_path, admin_audit_events_path, edit_admin_wine_path(id: wines(:rioja).id), admin_order_path(id: order.id) ]

    [ 390, 768, 1400 ].each do |width|
      page.driver.browser.manage.window.resize_to(width, 1000)
      paths.each do |path|
        visit path
        assert_selector "body[data-theme='autumn']"
        assert_selector "[data-admin-nav]", count: 1
        assert_selector "[data-admin-page-header] h1", count: 1
        assert_no_selector ".site-header"
        assert_no_selector ".site-footer"
        page.execute_script("document.querySelector('[data-admin-nav] a').focus()")
        assert_equal "solid", page.evaluate_script("getComputedStyle(document.querySelector('[data-admin-nav] a')).outlineStyle")
        assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
        assert_equal true, page.evaluate_script("Array.from(document.querySelectorAll('input, select, button')).every((element) => element.getBoundingClientRect().right <= window.innerWidth)")
        if width == 1400 && [ admin_orders_path, admin_audit_events_path ].include?(path)
          assert_equal true, page.evaluate_script("(() => { const controls = Array.from(document.querySelector('form[data-admin-filter-card] .card-body').children); return new Set(controls.map((control) => Math.round(control.getBoundingClientRect().top))).size === 1 })()")
        end
      end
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
