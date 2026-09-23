require "test_helper"

class DemoDataTest < ActiveSupport::TestCase
  test "resets the three order scenarios idempotently" do
    assert_difference "Order.count", 3 do
      DemoData.reset!(development: true)
    end

    assert_equal %w[received preparing shipped], DemoData::SCENARIOS.map { |scenario| Order.find_by(reference: scenario.fetch(:reference)).status }

    assert_no_difference "Order.count" do
      DemoData.reset!(development: true)
    end

    assert_equal 3, Order.where(reference: DemoData::SCENARIOS.pluck(:reference)).count
  end
end
