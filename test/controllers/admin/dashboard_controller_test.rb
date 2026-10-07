require "test_helper"

class AdminDashboardControllerTest < ActionDispatch::IntegrationTest
  test "admin navigation links to all management sections" do
    sign_in_as(users(:admin))

    get admin_path

    assert_response :success
    assert_select "[data-admin-nav] a[href='#{admin_path}']", text: /Dashboard/
    assert_select "[data-admin-nav] a[href='#{admin_wines_path}']", text: /Wines/
    assert_select "[data-admin-nav] a[href='#{admin_orders_path}']", text: /Orders/
    assert_select "[data-admin-nav] a[href='#{admin_audit_events_path}']", text: /Activity/
    assert_select "[data-admin-dashboard] .stats", count: 0
    assert_select "[data-admin-dashboard] [data-admin-quick-links]", count: 0
  end

  test "customer cannot access admin dashboard" do
    sign_in_as(users(:one))

    get admin_path

    assert_response :forbidden
  end

  test "admin dashboard shows the order and stock attention queues" do
    received = Order.create!(reference: "NBL-DASH-RECEIVED", name: "Ana García", email: "ana@example.com", phone: "+34 600 000 000", address: "Calle 7", city: "Madrid", postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850)
    preparing = Order.create!(reference: "NBL-DASH-PREPARING", name: "Luis García", email: "luis@example.com", phone: "+34 600 000 001", address: "Calle 8", city: "Madrid", postal_code: "28002", delivery_method: "standard", subtotal_cents: 1950)
    preparing.update!(status: "preparing")
    pending = Order.create!(reference: "NBL-DASH-PENDING", name: "Marta García", email: "marta@example.com", phone: "+34 600 000 002", address: "Calle 9", city: "Madrid", postal_code: "28003", delivery_method: "standard", subtotal_cents: 1850, shipping_cents: 495, total_cents: 2345, status: "awaiting_payment", payment_status: "pending")
    wines(:rioja).update!(stock: 1)
    sign_in_as(users(:admin))

    get admin_path

    assert_response :success
    assert_select "[data-admin-orders-queue]", text: /#{received.reference}/
    assert_select "[data-admin-orders-queue]", text: /#{preparing.reference}/
    assert_select "[data-admin-orders-queue]", text: /#{pending.reference}/
    assert_select "[data-admin-orders-queue]", text: /Payment pending/
    assert_select "[data-admin-orders-queue] a[href='#{admin_orders_path}']", text: "View all", count: 1
    assert_select "[data-admin-stock-queue]", text: /Crianza de la Tierra/
    assert_select "[data-admin-stock-queue] a[href='#{admin_wines_path(stock_status: "low_stock") }']", text: "View all", count: 1
    assert_select "[data-admin-dashboard] .stats", count: 0
    assert_select "[data-admin-dashboard] [data-admin-recent-orders]", count: 0
  end

  test "admin dashboard explains when both attention queues are empty" do
    Order.delete_all
    Wine.update_all(stock: Wine::LOW_STOCK_THRESHOLD + 1)
    sign_in_as(users(:admin))

    get admin_path

    assert_response :success
    assert_select "[data-admin-orders-queue]", text: /No orders need review\./
    assert_select "[data-admin-stock-queue]", text: /No wines need replenishment\./
  end
end
