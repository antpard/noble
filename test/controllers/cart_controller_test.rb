require "test_helper"

class CartControllerTest < ActionDispatch::IntegrationTest
  test "adding a wine redirects to cart with selected quantity" do
    assert_difference -> { FunnelEvent.where(event_name: "cart_item_added").count }, 1 do
      post cart_items_path, params: { wine_id: wines(:rioja).id, quantity: 2 }
    end

    assert_redirected_to cart_path
    follow_redirect!
    assert_select "[data-cart-line]", count: 1
    assert_select "#cart_summary", /37.00 €/
    assert_select "input[aria-label='Quantity for Crianza de la Tierra'][value='2']"
    assert_select "a[aria-label='Cart, 2 items']"
  end

  test "invalid add quantity explains the error without changing the cart" do
    post cart_items_path, params: { wine_id: wines(:rioja).id, quantity: "not-a-number" }

    assert_redirected_to wines_path
    follow_redirect!
    assert_select "[role='alert']", /Quantity must be at least 1/
    assert_select "a[aria-label='Cart, 0 items']"
  end

  test "empty cart renders a catalog link" do
    assert_difference -> { FunnelEvent.where(event_name: "cart_viewed").count }, 1 do
      get cart_path
    end

    assert_response :success
    assert_select "[data-empty-cart] a[href='#{wines_path}']"
    assert_select "a[aria-label='Cart, 0 items']"
  end

  test "updating a cart line changes the quantity" do
    post cart_items_path, params: { wine_id: wines(:rioja).id, quantity: 1 }
    patch cart_item_path(id: wines(:rioja)), params: { quantity: 3 }

    assert_redirected_to cart_path
    follow_redirect!
    assert_select "input[aria-label='Quantity for Crianza de la Tierra'][value='3']"
  end

  test "invalid cart quantity preserves the current line and explains the error" do
    post cart_items_path, params: { wine_id: wines(:rioja).id, quantity: 2 }

    patch cart_item_path(id: wines(:rioja)), params: { quantity: 0 }

    assert_redirected_to cart_path
    follow_redirect!
    assert_select "[role='alert']", /Quantity must be at least 1/
    assert_select "input[aria-label='Quantity for Crianza de la Tierra'][value='2']"
  end

  test "cart explains when a requested quantity is capped by stock" do
    post cart_items_path, params: { wine_id: wines(:rioja).id, quantity: 1 }

    patch cart_item_path(id: wines(:rioja)), params: { quantity: 99 }

    assert_redirected_to cart_path
    follow_redirect!
    assert_select "[role='status']", /Only 3 available/
    assert_select "input[aria-label='Quantity for Crianza de la Tierra'][value='3']"
  end

  test "cart explains when a saved line is no longer available" do
    post cart_items_path, params: { wine_id: wines(:rioja).id, quantity: 1 }
    wines(:rioja).update!(stock: 0)

    get cart_path

    assert_response :success
    assert_select "[role='alert']", /no longer available/
    assert_select "a[aria-label='Cart, 1 item']"
    assert_select "body", /Crianza de la Tierra is no longer available/
    assert_select "form[action='#{cart_item_path(id: wines(:rioja))}'][method='post']"

    delete cart_item_path(id: wines(:rioja))

    assert_redirected_to cart_path
    follow_redirect!
    assert_select "[role='alert']", count: 0
  end

  test "blocks checkout and offers recovery when a cart has an unavailable line" do
    post cart_items_path, params: { wine_id: wines(:rioja).id, quantity: 1 }
    wines(:out_of_stock).update!(stock: 1)
    post cart_items_path, params: { wine_id: wines(:out_of_stock).id, quantity: 1 }
    wines(:rioja).update!(stock: 0)

    get cart_path

    assert_response :success
    assert_select "[role='alert']", /Remove them before continuing/
    assert_select "a[href='#{checkout_path}']", count: 0
    assert_select "button", "Remove"
  end

  test "missing wine feedback uses an alert region" do
    post cart_items_path, params: { wine_id: 999_999, quantity: 1 }

    assert_redirected_to wines_path
    follow_redirect!
    assert_select "[role='alert']", /no longer available/
  end
end
