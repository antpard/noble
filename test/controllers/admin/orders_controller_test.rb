require "test_helper"

class AdminOrdersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @order = Order.create!(reference: "NBL-ADMIN", name: "Ana García", email: "ana@example.com", phone: "+34 600 000 000", address: "Calle 7", city: "Madrid", postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850)
    @order.items.create!(wine: wines(:rioja), name: "Crianza de la Tierra", producer: "Bodega Noble", quantity: 1, unit_price_cents: 1850, line_total_cents: 1850)
  end

  test "admin searches and filters orders" do
    sign_in_as(users(:admin))
    get admin_orders_path, params: { q: "ana", status: "received" }
    assert_response :success
    assert_select "[data-admin-page-header] h1", text: "Orders"
    assert_select "form[data-admin-filter-card]"
    assert_select "form[data-admin-filter-card][data-turbo-frame='admin-orders-results']"
    assert_select "form .input, form .select"
    assert_select "form .btn"
    assert_select ".card"
    assert_select ".badge"
    assert_select "form[data-admin-filter-card]"
    assert_select "[data-admin-order-row]", count: 1
    assert_select "[data-admin-order-row]", text: /NBL-ADMIN/
    assert_select "[data-admin-order-row]", text: /Ana García/
    assert_select "[data-admin-order-row]", text: /ana@example.com/
    assert_select "[data-admin-order-row]", text: /€18\.50/
    assert_select "[data-admin-order-row]", text: /Paid/
  end

  test "orders frame request includes filtered rows and the current CSV download URL" do
    sign_in_as(users(:admin))

    get admin_orders_path, params: { q: "NBL-ADMIN", status: "received" }, headers: { "Turbo-Frame" => "admin-orders-results" }

    assert_response :success
    assert_select "turbo-frame#admin-orders-results[data-turbo-action='advance'] [data-admin-order-row]", count: 1
    assert_select "turbo-frame#admin-orders-results a[data-turbo='false'][href*='q=NBL-ADMIN'][href*='status=received'][href*='format=csv']", text: "Export CSV"
  end

  test "admin filters orders by dates and paginates results" do
    21.times do |index|
      Order.create!(reference: "NBL-PAGE-#{index}", name: "Customer #{index}", email: "customer#{index}@example.com", phone: "+34 600 000 000", address: "Calle 7", city: "Madrid", postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850)
    end
    sign_in_as(users(:admin))

    get admin_orders_path, params: { from: Date.current.iso8601, to: "invalid", page: 2 }

    assert_response :success
    assert_select "[data-admin-order-row]", count: 2
    assert_select ".join", text: /Page 2 of 2/
    assert_select "[data-admin-date-picker] input[name='from'][value='#{Date.current.iso8601}']", count: 1
    assert_select "[data-admin-date-picker] input[name='to'][value='invalid']", count: 0
    assert_select "[data-admin-date-picker] input[name='to']", count: 1
  end

  test "admin can export the filtered orders as CSV" do
    sign_in_as(users(:admin))

    get admin_orders_path, params: { q: "NBL-ADMIN", format: :csv }

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_includes response.body, "NBL-ADMIN"
    assert_includes response.body, "reference,status,payment_status,customer,email,subtotal_cents,shipping_cents,total_cents,created_at"
  end

  test "admin sees order detail and advances only to next status" do
    sign_in_as(users(:admin))
    get admin_order_path(id: @order.id)
    assert_response :success
    assert_select "h1", /NBL-ADMIN/
    assert_select "[data-admin-order-detail] .card"
    assert_select "[data-admin-order-detail] .badge"
    assert_select "[data-admin-order-detail]", text: /Crianza de la Tierra/
    assert_select "[data-admin-order-detail]", text: /Total/
    assert_select "[data-admin-order-payment-status]", /Paid/
    assert_select "[data-admin-order-detail]", text: /Delivery/
    assert_select "[data-admin-order-detail] .badge", count: 3

    patch update_status_admin_order_path(id: @order.id), params: { status: "preparing" }
    assert_redirected_to admin_order_path(id: @order.id)
    assert_equal "preparing", @order.reload.status

    get admin_order_path(id: @order.id)
    assert_select "[data-admin-page-header] h1", text: /NBL-ADMIN/
    assert_select "[data-admin-latest-audit-event]", text: /Order status changed/
    assert_select "[data-admin-latest-audit-event] a[href*='auditable_type=Order']"

    patch update_status_admin_order_path(id: @order.id), params: { status: "shipped" }
    assert_redirected_to admin_order_path(id: @order.id)
    assert_equal "shipped", @order.reload.status
  end

  test "invalid transition returns 422 unchanged" do
    sign_in_as(users(:admin))
    patch update_status_admin_order_path(id: @order.id), params: { status: "shipped" }
    assert_response :unprocessable_entity
    assert_equal "received", @order.reload.status
  end

  test "admin cannot advance an unpaid order" do
    unpaid = Order.create!(
      reference: "NBL-UNPAID-ADMIN", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle 7", city: "Madrid", postal_code: "28001",
      delivery_method: "standard", subtotal_cents: 1850, shipping_cents: 495, total_cents: 2345,
      status: "awaiting_payment", payment_status: "pending"
    )
    sign_in_as(users(:admin))

    patch update_status_admin_order_path(id: unpaid.id), params: { status: "preparing" }

    assert_response :unprocessable_entity
    assert_equal "pending", unpaid.reload.payment_status
    assert_equal "awaiting_payment", unpaid.status
  end

  test "Turbo status update replaces the status panel, latest audit event and feedback" do
    sign_in_as(users(:admin))

    patch update_status_admin_order_path(id: @order.id), params: { status: "preparing" }, headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_equal "preparing", @order.reload.status
    assert_select "turbo-stream[action='replace'][target='admin-order-status']", text: /Preparing/
    assert_select "turbo-stream[action='replace'][target='admin-order-latest-audit-event']", text: /Order status changed/
    assert_select "turbo-stream[action='replace'][target='admin-feedback']", text: /Order status updated/
  end

  test "invalid Turbo status transition returns 422 with the current order unchanged" do
    sign_in_as(users(:admin))

    patch update_status_admin_order_path(id: @order.id), params: { status: "shipped" }, headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :unprocessable_entity
    assert_equal "received", @order.reload.status
    assert_select "turbo-stream[action='replace'][target='admin-order-status']", text: /invalid order status transition/
  end

  test "customers cannot request order frames or Turbo status mutations" do
    sign_in_as(users(:one))

    get admin_orders_path, headers: { "Turbo-Frame" => "admin-orders-results" }
    assert_response :forbidden

    patch update_status_admin_order_path(id: @order.id), params: { status: "preparing" }, headers: { "Accept" => "text/vnd.turbo-stream.html" }
    assert_response :forbidden
    assert_equal "received", @order.reload.status
  end

  private

  def admin_orders_path
    Rails.application.routes.url_helpers.admin_orders_path
  end
end
