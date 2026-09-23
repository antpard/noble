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
end
