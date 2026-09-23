require "test_helper"

class OrdersControllerTest < ActionDispatch::IntegrationTest
  test "confirmation loads a persisted order by reference" do
    order = Order.create!(
      reference: "NBL-ABC123", name: "Ana García", email: "ana@example.com",
      phone: "+34 600 000 000", address: "Calle del Vino 7", city: "Madrid",
      postal_code: "28001", delivery_method: "standard", subtotal_cents: 1850
    )
    order.items.create!(
      wine: wines(:rioja), name: wines(:rioja).name, producer: wines(:rioja).producer,
      quantity: 1, unit_price_cents: 1850, line_total_cents: 1850
    )

    get order_confirmation_path(order.reference)

    assert_response :success
    assert_select "[data-order-confirmation]"
    assert_select "h1", /Order confirmed/
    assert_select "body", /NBL-ABC123/
    assert_select "body", /Standard delivery · 2–4 days/
    assert_select "body", /Subtotal/
    assert_select "body", /18.50 €/
  end

  test "missing confirmation redirects to the catalog" do
    get order_confirmation_path("NOBODY")

    assert_redirected_to wines_path
  end
end
