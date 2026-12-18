require "test_helper"

class StorefrontControllerTest < ActionDispatch::IntegrationTest
  test "home exposes shareable SEO metadata" do
    get root_path

    assert_response :success
    assert_select "meta[name='description'][content=?]", I18n.t("seo.home_description")
    assert_select "link[rel='canonical'][href='http://www.example.com/']"
    assert_select "meta[property='og:title'][content=?]", I18n.t("seo.home_title")
    assert_select "meta[property='og:description'][content=?]", I18n.t("seo.home_description")
  end

  test "catalog filters by type and renders matching wines" do
    assert_difference -> { FunnelEvent.where(event_name: "catalog_viewed").count }, 1 do
      get wines_path, params: { type: "Red" }
    end

    assert_response :success
    assert_select "meta[name='description'][content=?]", I18n.t("seo.catalog_description")
    assert_select "link[rel='canonical'][href='http://www.example.com/wines']"
    assert_select "form[aria-label='Search and filter wines']"
    assert_select "select[name='type']"
    assert_select "select[name='region']"
    assert_select "select[name='price_max']"
    assert_select "select[name='availability']"
    assert_select "select[name='sort']"
    assert_select "turbo-frame#catalog_results"
    assert_select "turbo-frame#catalog_results article", count: 1
    assert_select "turbo-frame#catalog_results article a[aria-label='Bottle of Crianza de la Tierra']"
    assert_select "[data-empty-catalog]", count: 0
  end

  test "catalog renders an empty state for unmatched search" do
    get wines_path, params: { q: "not a real wine" }

    assert_response :success
    assert_select "[data-empty-catalog]"
    assert_select "[data-empty-catalog] a[href='#{wines_path}']"
  end

  test "catalog can show unavailable wines with their stock state" do
    get wines_path, params: { availability: "all" }

    assert_response :success
    assert_select "turbo-frame#catalog_results article", count: 2
    assert_select "turbo-frame#catalog_results .text-error", count: 1
    assert_select "select[name='availability'] option[selected][value='all']"
  end

  test "public catalog excludes hidden wines even when showing all stock states" do
    get wines_path, params: { availability: "all" }

    assert_response :success
    assert_select "turbo-frame#catalog_results article", count: 2
    assert_select "turbo-frame#catalog_results article", text: /Crianza de la Tierra/
    assert_select "turbo-frame#catalog_results article", text: /Hidden Reserve/, count: 0
  end

  test "catalog exposes sorting controls" do
    get wines_path, params: { sort: "price_high" }

    assert_response :success
    assert_select "select[name='sort'] option[selected][value='price_high']"
  end

  test "catalog normalizes unsupported filter parameters" do
    get wines_path, params: { availability: "retired", sort: "random" }

    assert_response :success
    assert_select "select[name='availability'] option[selected][value='available']"
    assert_select "select[name='sort'] option[selected][value='name']"
  end
end
