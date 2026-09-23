require "test_helper"

class WineTest < ActiveSupport::TestCase
  test "search matches wine name and producer case insensitively" do
    assert_equal [ wines(:rioja) ], Wine.search("bodega").to_a
  end

  test "available excludes wines with no stock" do
    assert_equal [ wines(:rioja) ], Wine.available.to_a
  end

  test "filter combines type, region, and maximum price" do
    assert_equal [ wines(:rioja) ], Wine.filter(type: "Red", region: "Rioja", price_max: 2500).to_a
  end

  test "filter can include unavailable wines and sort by highest price" do
    assert_equal [ wines(:out_of_stock), wines(:rioja) ], Wine.filter(availability: "all", sort: "price_high").to_a
  end

  test "rejects negative stock and non-positive prices" do
    wine = wines(:rioja).dup
    wine.stock = -1
    wine.price_cents = 0

    assert_not wine.valid?
    assert_includes wine.errors[:stock], "must be greater than or equal to 0"
    assert_includes wine.errors[:price_cents], "must be greater than 0"
  end
end
