require "test_helper"

class WinesControllerTest < ActionDispatch::IntegrationTest
  test "product detail renders wine information" do
    assert_difference -> { FunnelEvent.where(event_name: "product_viewed").count }, 1 do
      get wine_path(id: wines(:rioja))
    end

    assert_response :success
    assert_select "meta[name='description'][content*='Cherry, cedar']"
    assert_select "link[rel='canonical'][href='http://www.example.com/wines/crianza-de-la-tierra']"
    assert_select "meta[property='og:title'][content='Crianza de la Tierra — Noble']"
    assert_select "script[type='application/ld+json']", /Crianza de la Tierra/
    assert_select "script[type='application/ld+json']", /InStock/
    assert_select "h1", "Crianza de la Tierra"
    assert_select "dt", "Good for"
    assert_select "dt", text: "Good for" do
      assert_select "+ dd", /Weeknight table/
    end
    assert_select "[data-add-to-cart]"
    assert_select ".text-success", /In stock/
    assert_select "input[name='quantity'][max='3']"
  end

  test "product detail explains when a wine is unavailable" do
    get wine_path(id: wines(:out_of_stock))

    assert_response :success
    assert_select "body", /This bottle is currently unavailable/
    assert_select "[data-add-to-cart]", count: 0
    assert_select "form[action='#{cart_items_path}']", count: 0
  end

  test "product detail shows related wines" do
    related = wines(:rioja).dup
    related.assign_attributes(name: "Rioja Companion", slug: "rioja-companion", price_cents: 1900)
    related.save!

    get wine_path(id: wines(:rioja))

    assert_response :success
    assert_select "[data-related-wines] article", count: 1
    assert_select "[data-related-wines]", /Rioja Companion/
  end

  test "unknown wine renders not found" do
    get wine_path(id: "missing-wine")

    assert_response :not_found
  end

  test "hidden wine detail is not public" do
    get wine_path(id: wines(:hidden))

    assert_response :not_found
  end

  test "related wines exclude hidden records" do
    hidden_related = wines(:hidden).dup
    hidden_related.assign_attributes(name: "Hidden Companion", slug: "hidden-companion", active: false)
    hidden_related.save!

    get wine_path(id: wines(:rioja))

    assert_select "[data-related-wines]", text: /Hidden Companion/, count: 0
  end
end
