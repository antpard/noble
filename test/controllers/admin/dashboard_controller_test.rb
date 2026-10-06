require "test_helper"

class AdminDashboardControllerTest < ActionDispatch::IntegrationTest
  test "admin dashboard links to wine catalog and orders" do
    sign_in_as(users(:admin))

    get admin_path

    assert_response :success
    assert_select "a[href='#{admin_wines_path}']", text: /Wine catalog/
    assert_select "a[href='#{admin_orders_path}']", text: /Orders/
    assert_select "a[href='#{admin_audit_events_path}']", text: /Activity/
    assert_select "[data-admin-nav] .menu"
    assert_select "[data-admin-status-badge].badge"
    assert_select ".stats .stat", minimum: 3
    assert_select ".card"
  end

  test "customer cannot access admin dashboard" do
    sign_in_as(users(:one))

    get admin_path

    assert_response :forbidden
  end

  test "admin dashboard shows operational metrics and alerts" do
    Order.create!(reference: "NBL-DASH", name: "Ana García", email: "ana@example.com", phone: "+34 600 000 000", address: "Calle 7", city: "Madrid", postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850)
    wines(:rioja).update!(stock: 1)
    sign_in_as(users(:admin))

    get admin_path

    assert_response :success
    assert_select ".stats .stat", text: /Pending orders.*1/m
    assert_select ".stats .stat", text: /Low stock.*1/m
    assert_select "[data-admin-dashboard]", text: /NBL-DASH/
    assert_select "[data-admin-dashboard]", text: /Crianza de la Tierra/
  end
end
