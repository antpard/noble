require "test_helper"

class SpainDeliveryCoverageTest < ActiveSupport::TestCase
  test "accepts mainland and Balearic five digit postcodes" do
    assert SpainDeliveryCoverage.covers?("28001")
    assert SpainDeliveryCoverage.covers?("07001")
  end

  test "rejects Canary Islands, Ceuta, Melilla, malformed and blank postcodes" do
    %w[35001 38001 51001 52001 2800 280010].each do |postal_code|
      assert_not SpainDeliveryCoverage.covers?(postal_code), "#{postal_code} must be outside delivery coverage"
    end

    assert_not SpainDeliveryCoverage.covers?("")
    assert_not SpainDeliveryCoverage.covers?(nil)
    assert_not SpainDeliveryCoverage.covers?("28A01")
  end
end
