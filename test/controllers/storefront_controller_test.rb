require "test_helper"

class StorefrontControllerTest < ActionDispatch::IntegrationTest
  test "catalog filters by type and renders matching wines" do
    get wines_path, params: { type: "Red" }

    assert_response :success
    assert_select "[data-wine-card]", count: 1
    assert_select "[data-empty-catalog]", count: 0
  end

  test "catalog renders an empty state for unmatched search" do
    get wines_path, params: { q: "not a real wine" }

    assert_response :success
    assert_select "[data-empty-catalog]"
    assert_select "[data-empty-catalog] a[href='#{wines_path}']"
  end
end
