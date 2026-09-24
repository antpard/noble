require "test_helper"

class AdminOrdersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @order = Order.create!(reference: "NBL-ADMIN", name: "Ana García", email: "ana@example.com", phone: "+34 600 000 000", address: "Calle 7", city: "Madrid", postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850)
  end

  test "admin searches and filters orders" do
    sign_in_as(users(:admin))
    get admin_orders_path, params: { q: "ana", status: "received" }
    assert_response :success
    assert_select "form.filter-bar.admin-filters--orders"
    assert_select "[data-admin-order-row]", count: 1
  end

  test "admin sees order detail and advances only to next status" do
    sign_in_as(users(:admin))
    get admin_order_path(@order.id)
    assert_response :success
    assert_select "h1", /NBL-ADMIN/

    patch update_status_admin_order_path(@order.id), params: { status: "preparing" }
    assert_redirected_to admin_order_path(@order.id)
    assert_equal "preparing", @order.reload.status

    get admin_order_path(@order.id)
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
