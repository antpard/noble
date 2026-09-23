require "test_helper"

module Internal
  class FunnelControllerTest < ActionDispatch::IntegrationTest
  test "development funnel report renders the selected window" do
    FunnelEvent.track("catalog_viewed")
    FunnelEvent.track("product_viewed")

    get "/internal/funnel", params: { days: 7 }

    assert_response :success
    assert_select "[data-funnel-report]"
    assert_select "[data-funnel-window]", /Last 7 days/
    assert_select "[data-funnel-step]", count: FunnelEvent::EVENT_NAMES.length
    assert_select "[data-funnel-step='catalog_viewed']", /1/
    assert_select "[data-funnel-step='product_viewed']", /100.0%/
  end

  test "funnel report clamps its window to one through ninety days" do
    get "/internal/funnel", params: { days: 999 }

    assert_response :success
    assert_select "[data-funnel-window]", /Last 90 days/
  end

  test "funnel report is unavailable outside development and test" do
    environment = Rails.env
    development = environment.instance_variable_get(:@development)
    test_environment = environment.instance_variable_get(:@test)
    environment.instance_variable_set(:@development, false)
    environment.instance_variable_set(:@test, false)

    get "/internal/funnel"
  ensure
    environment.instance_variable_set(:@development, development)
    environment.instance_variable_set(:@test, test_environment)

    assert_response :not_found
  end
  end
end
