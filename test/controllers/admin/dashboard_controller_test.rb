require "test_helper"

class AdminDashboardControllerTest < ActionDispatch::IntegrationTest
  test "admin dashboard links to wine catalog and orders" do
    sign_in_as(users(:admin))

    get admin_path

    assert_response :success
    assert_select "a[href='#{admin_wines_path}']", text: /Wine catalog/
    assert_select "a[href='#{admin_orders_path}']", text: /Orders/
    assert_select "a[href='#{admin_audit_events_path}']", text: /Activity/
  end

  test "customer cannot access admin dashboard" do
    sign_in_as(users(:one))

    get admin_path

    assert_response :forbidden
  end
end
