require "test_helper"

class FunnelEventTest < ActiveSupport::TestCase
  test "tracks only supported funnel events" do
    assert FunnelEvent.track("catalog_viewed")
    assert FunnelEvent.track("product_viewed")
    assert FunnelEvent.track("cart_item_added")
    assert_raises(ArgumentError) { FunnelEvent.track("email_captured") }
  end

  test "counts events by name" do
    FunnelEvent.track("catalog_viewed")
    FunnelEvent.track("catalog_viewed")
    FunnelEvent.track("cart_viewed")

    assert_equal 2, FunnelEvent.counts.fetch("catalog_viewed")
    assert_equal 1, FunnelEvent.counts.fetch("cart_viewed")
  end

  test "builds a funnel report with step conversion rates" do
    4.times { FunnelEvent.track("catalog_viewed") }
    3.times { FunnelEvent.track("product_viewed") }
    2.times { FunnelEvent.track("cart_item_added") }
    FunnelEvent.track("cart_viewed")
    FunnelEvent.track("checkout_viewed")
    FunnelEvent.track("order_completed")

    report = FunnelEvent.funnel_report

    assert_equal 4, report.fetch("catalog_viewed").fetch(:count)
    assert_nil report.fetch("catalog_viewed").fetch(:conversion_rate)
    assert_equal 75.0, report.fetch("product_viewed").fetch(:conversion_rate)
    assert_equal 66.7, report.fetch("cart_item_added").fetch(:conversion_rate)
    assert_equal 50.0, report.fetch("cart_viewed").fetch(:conversion_rate)
    assert_equal 100.0, report.fetch("checkout_viewed").fetch(:conversion_rate)
    assert_equal 100.0, report.fetch("order_completed").fetch(:conversion_rate)
  end
end
