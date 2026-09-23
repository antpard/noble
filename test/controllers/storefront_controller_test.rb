require "test_helper"

class StorefrontControllerTest < ActionDispatch::IntegrationTest
  test "catalog filters by type and renders matching wines" do
    assert_difference -> { FunnelEvent.where(event_name: "catalog_viewed").count }, 1 do
      get wines_path, params: { type: "Red" }
    end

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

  test "catalog can show unavailable wines with their stock state" do
    get wines_path, params: { availability: "all" }

    assert_response :success
    assert_select "[data-wine-card]", count: 2
    assert_select "[data-wine-card][data-availability='unavailable']", count: 1
    assert_select "select[name='availability'] option[selected][value='all']"
  end

  test "catalog exposes sorting controls" do
    get wines_path, params: { sort: "price_high" }

    assert_response :success
    assert_select "select[name='sort'] option[selected][value='price_high']"
  end
end
