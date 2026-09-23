require "test_helper"

class WinesControllerTest < ActionDispatch::IntegrationTest
  test "product detail renders wine information" do
    get wine_path(wines(:rioja))

    assert_response :success
    assert_select "h1", "Crianza de la Tierra"
    assert_select "[data-add-to-cart]"
  end

  test "unknown wine renders not found" do
    get wine_path("missing-wine")

    assert_response :not_found
  end
end
