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

  test "counts only events inside an explicit time window" do
    window_start = Time.utc(2026, 1, 1, 12, 0, 0)
    window_end = window_start + 1.hour
    FunnelEvent.create!(event_name: "catalog_viewed", created_at: window_start - 1.second)
    FunnelEvent.create!(event_name: "catalog_viewed", created_at: window_start)
    FunnelEvent.create!(event_name: "catalog_viewed", created_at: window_end)

    counts = FunnelEvent.counts(since: window_start, until_time: window_end)

    assert_equal 1, counts.fetch("catalog_viewed")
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
    assert_not report.fetch("product_viewed").fetch(:inconsistent)
    assert_equal 66.7, report.fetch("cart_item_added").fetch(:conversion_rate)
    assert_equal 50.0, report.fetch("cart_viewed").fetch(:conversion_rate)
    assert_equal 100.0, report.fetch("checkout_viewed").fetch(:conversion_rate)
    assert_equal 100.0, report.fetch("order_completed").fetch(:conversion_rate)
  end

  test "builds an empty report with every stage and no conversion rates" do
    report = FunnelEvent.funnel_report(since: 1.hour.ago)

    assert_equal FunnelEvent::EVENT_NAMES, report.keys
    assert report.values.all? { |stage| stage.fetch(:count).zero? }
    assert report.values.all? { |stage| stage.fetch(:conversion_rate).nil? }
    assert report.values.none? { |stage| stage.fetch(:inconsistent) }
  end

  test "flags a funnel stage that exceeds its previous stage" do
    2.times { FunnelEvent.track("catalog_viewed") }
    3.times { FunnelEvent.track("product_viewed") }

    report = FunnelEvent.funnel_report

    assert_equal 150.0, report.fetch("product_viewed").fetch(:conversion_rate)
    assert report.fetch("product_viewed").fetch(:inconsistent)
  end
end
