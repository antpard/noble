require "test_helper"

class AdminOrdersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @order = Order.create!(reference: "NBL-ADMIN", name: "Ana García", email: "ana@example.com", phone: "+34 600 000 000", address: "Calle 7", city: "Madrid", postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850)
  end

  test "admin searches and filters orders" do
    sign_in_as(users(:admin))
    get admin_orders_path, params: { q: "ana", status: "received" }
    assert_response :success
    assert_select "[data-admin-page-header] h1", text: "Orders"
    assert_select "form.admin-filter-bar"
    assert_select "form .input, form .select"
    assert_select "form .btn"
    assert_select ".card"
    assert_select ".badge"
    assert_select "form.admin-filter-bar"
    assert_select "[data-admin-order-row]", count: 1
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
  end

  test "admin can export the filtered orders as CSV" do
    sign_in_as(users(:admin))

    get admin_orders_path, params: { q: "NBL-ADMIN", format: :csv }

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_includes response.body, "NBL-ADMIN"
    assert_includes response.body, "reference,status,customer,email,subtotal_cents,created_at"
  end

  test "admin sees order detail and advances only to next status" do
    sign_in_as(users(:admin))
    get admin_order_path(@order.id)
    assert_response :success
    assert_select "h1", /NBL-ADMIN/
    assert_select "[data-admin-order-detail].card"
    assert_select "[data-admin-order-detail] .badge"

    patch update_status_admin_order_path(@order.id), params: { status: "preparing" }
    assert_redirected_to admin_order_path(@order.id)
    assert_equal "preparing", @order.reload.status

    get admin_order_path(@order.id)
    assert_select "[data-admin-page-header] h1", text: /NBL-ADMIN/
    assert_select "[data-admin-audit-history]", text: /Order status changed/

    patch update_status_admin_order_path(@order.id), params: { status: "shipped" }
    assert_redirected_to admin_order_path(@order.id)
    assert_equal "shipped", @order.reload.status
  end

  test "invalid transition returns 422 unchanged" do
    sign_in_as(users(:admin))
    patch update_status_admin_order_path(@order.id), params: { status: "shipped" }
    assert_response :unprocessable_entity
    assert_equal "received", @order.reload.status
  end

  private

  def admin_orders_path
    Rails.application.routes.url_helpers.admin_orders_path
  end
end
