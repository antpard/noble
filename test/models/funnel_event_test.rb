require "test_helper"

class FunnelEventTest < ActiveSupport::TestCase
  test "tracks only supported funnel events" do
    assert FunnelEvent.track("catalog_viewed")
    assert_raises(ArgumentError) { FunnelEvent.track("email_captured") }
  end

  test "counts events by name" do
    FunnelEvent.track("catalog_viewed")
    FunnelEvent.track("catalog_viewed")
    FunnelEvent.track("cart_viewed")

    assert_equal 2, FunnelEvent.counts.fetch("catalog_viewed")
    assert_equal 1, FunnelEvent.counts.fetch("cart_viewed")
  end
end
