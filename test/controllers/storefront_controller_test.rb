require "test_helper"

class StorefrontControllerTest < ActionDispatch::IntegrationTest
  test "home exposes shareable SEO metadata" do
    get root_path

    assert_response :success
    assert_select "meta[name='description'][content*='expressive wines']"
    assert_select "link[rel='canonical'][href='http://www.example.com/']"
    assert_select "meta[property='og:title'][content='Noble — wines for the table']"
    assert_select "meta[property='og:description'][content*='expressive wines']"
  end

  test "catalog filters by type and renders matching wines" do
    assert_difference -> { FunnelEvent.where(event_name: "catalog_viewed").count }, 1 do
      get wines_path, params: { type: "Red" }
    end

    assert_response :success
    assert_select "meta[name='description'][content*='collection']"
    assert_select "link[rel='canonical'][href='http://www.example.com/wines']"
    assert_select "form[aria-label='Filter wines']"
    assert_select "select[aria-label='Wine type']"
    assert_select "select[aria-label='Region']"
    assert_select "select[aria-label='Maximum price']"
    assert_select "select[aria-label='Availability']"
    assert_select "select[aria-label='Sort wines']"
    assert_select "[data-catalog-results][aria-live='polite']"
    assert_select "[data-wine-card]", count: 1
    assert_select "[data-wine-card] a.wine-card__cta[aria-label='View Crianza de la Tierra']"
    assert_select "[data-wine-card] a.wine-card__visual", count: 0
    assert_select "[data-empty-catalog]", count: 0
  end

  test "catalog renders an empty state for unmatched search" do
    get wines_path, params: { q: "not a real wine" }

    assert_response :success
    assert_select "[data-empty-catalog]"
    assert_select "[data-empty-catalog] a[href='#{wines_path}']"
    assert_select "[data-empty-catalog] .empty-state__glyph[aria-hidden='true']"
  end

  test "catalog can show unavailable wines with their stock state" do
    get wines_path, params: { availability: "all" }

    assert_response :success
    assert_select "[data-wine-card]", count: 2
    assert_select "[data-wine-card][data-availability='unavailable']", count: 1
    assert_select "select[name='availability'] option[selected][value='all']"
  end

  test "public catalog excludes hidden wines even when showing all stock states" do
    get wines_path, params: { availability: "all" }

    assert_response :success
    assert_select "[data-wine-card]", count: 2
    assert_select "[data-wine-card]", text: /Crianza de la Tierra/
    assert_select "[data-wine-card]", text: /Hidden Reserve/, count: 0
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
