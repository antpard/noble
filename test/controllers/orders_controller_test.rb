require "test_helper"

class OrdersControllerTest < ActionDispatch::IntegrationTest
  test "missing confirmation redirects to the catalog" do
    get order_confirmation_path("NOBODY")

    assert_redirected_to wines_path
  end
end
