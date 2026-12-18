require "test_helper"

class AdminWinesControllerTest < ActionDispatch::IntegrationTest
  test "admin lists wines with search and status filters" do
    sign_in_as(users(:admin))

    get admin_wines_path, params: { q: "Crianza", status: "active" }

    assert_response :success
    assert_select "[data-admin-page-header] h1", text: "Wine catalog"
    assert_select "form[data-admin-filter-card]"
    assert_select "[data-admin-status-badge]"
    assert_select "[data-admin-bulk-panel]"
    assert_select "form[data-admin-filter-card] + form[data-admin-bulk-panel]", count: 1
    assert_select "form input.input, form select.select"
    assert_select "form .btn"
    assert_select "[data-admin-page-header] a[href='#{admin_wines_path}']", count: 0
    assert_select "[data-admin-wine-row]", count: 1
    assert_select "[data-admin-wine-row]", text: /Crianza de la Tierra/
    assert_select "[data-admin-wine-row] [data-admin-stock-badge]", text: "3 in stock", count: 1
    assert_select "form[data-admin-filter-card][data-turbo-frame='admin-wines-results']"
    assert_select "turbo-frame#admin-wines-results [data-admin-wine-row]", count: 1
  end

  test "catalog frame requests return the filtered results frame" do
    sign_in_as(users(:admin))

    get admin_wines_path, params: { q: "Crianza", status: "active" }, headers: { "Turbo-Frame" => "admin-wines-results" }

    assert_response :success
    assert_select "turbo-frame#admin-wines-results[data-turbo-action='advance'] [data-admin-wine-row]", count: 1
    assert_select "turbo-frame#admin-wines-results [data-admin-wine-row]", text: /Crianza de la Tierra/
  end

  test "admin catalog distinguishes a search with no results" do
    sign_in_as(users(:admin))

    get admin_wines_path, params: { q: "not-a-real-wine" }

    assert_response :success
    assert_select "[data-admin-empty-state]", text: /No wines found/
    assert_select "[data-admin-empty-state].card"
    assert_select "[data-admin-wine-row]", count: 0
  end

  test "admin search matches slug, type, country, and producer" do
    sign_in_as(users(:admin))

    get admin_wines_path, params: { q: "spain" }

    assert_response :success
    assert_select "[data-admin-wine-row]", count: 3
    assert_select "[data-admin-wine-row]", text: /Crianza de la Tierra/
    assert_select "[data-admin-wine-row]", text: /Hidden Reserve/
  end

  test "admin can create a wine" do
    sign_in_as(users(:admin))

    assert_difference "Wine.count", 1 do
      post admin_wines_path, params: { wine: valid_wine_params }
    end

    assert_redirected_to admin_wines_path
    assert_equal true, Wine.find_by!(slug: "new-admin-wine").active
  end

  test "admin can see wine audit history while editing" do
    wine = wines(:rioja)
    AdminAuditEvent.record!(actor: users(:admin), action: "wine.stock_changed", record: wine, before: { stock: 2 }, after: { stock: 3 })
    sign_in_as(users(:admin))

    get edit_admin_wine_path(id: wine.id)

    assert_response :success
    assert_select "[data-admin-latest-audit-event]", text: /Wine stock changed/
    assert_select "[data-admin-latest-audit-event] a[href*='auditable_type=Wine']"
  end

  test "invalid create renders 422 and preserves input" do
    sign_in_as(users(:admin))

    post admin_wines_path, params: { wine: valid_wine_params.merge(price_cents: 0) }

    assert_response :unprocessable_entity
    assert_select "[data-admin-form-errors][role='alert']"
    assert_select "input[name='wine[slug]'][value='new-admin-wine']"
  end

  test "invalid Turbo create replaces the form and preserves submitted fields" do
    sign_in_as(users(:admin))

    post admin_wines_path, params: { wine: valid_wine_params.merge(name: "Unfinished Vintage", price_cents: 0) }, headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :unprocessable_entity
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_select "turbo-stream[action='replace'][target='admin-wine-form']"
    assert_select "input[name='wine[name]'][value='Unfinished Vintage']"
    assert_select "[data-admin-form-errors][role='alert']"
  end

  test "active and role parameters cannot bypass their boundaries" do
    sign_in_as(users(:admin))
    wine = wines(:rioja)

    patch admin_wine_path(id: wine.id), params: { wine: valid_wine_params.merge(active: false, role: "admin") }

    assert_equal true, wine.reload.active
    assert_nil wine.attributes["role"]
  end

  test "admin toggles visibility without deleting the wine" do
    sign_in_as(users(:admin))
    wine = wines(:rioja)

    patch toggle_visibility_admin_wine_path(id: wine.id)

    assert_redirected_to admin_wines_path
    follow_redirect!
    assert_select "[data-admin-feedback].alert[role='status']"
    assert_not wine.reload.active
    assert Wine.exists?(wine.id)
  end

  test "Turbo visibility update refreshes currently filtered results and feedback" do
    sign_in_as(users(:admin))
    wine = wines(:rioja)

    patch toggle_visibility_admin_wine_path(id: wine.id), params: { q: "Crianza", status: "active" }, headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_not wine.reload.active?
    assert_select "turbo-stream[action='replace'][target='admin-wines-results']", text: /No wines found/
    assert_select "turbo-stream[action='replace'][target='admin-feedback']", text: /Wine hidden/
  end

  test "admin can apply a bulk visibility change and audit each wine" do
    admin = users(:admin)
    rioja = wines(:rioja)
    hidden = wines(:hidden)
    sign_in_as(admin)

    assert_difference -> { AdminAuditEvent.where(action: "wine.visibility_changed").count }, 1 do
      patch bulk_update_admin_wines_path, params: { wine_ids: [ rioja.id, hidden.id ], bulk_action: "publish" }
    end

    assert_redirected_to admin_wines_path
    assert rioja.reload.active?
    assert hidden.reload.active?
  end

  test "admin can set stock for selected wines" do
    sign_in_as(users(:admin))

    patch bulk_update_admin_wines_path, params: { wine_ids: [ wines(:rioja).id, wines(:out_of_stock).id ], bulk_action: "set_stock", stock: 7 }

    assert_redirected_to admin_wines_path
    assert_equal 7, wines(:rioja).reload.stock
    assert_equal 7, wines(:out_of_stock).reload.stock
  end

  test "Turbo stock update refreshes results and records the audit event" do
    sign_in_as(users(:admin))
    wine = wines(:rioja)

    patch stock_admin_wine_path(id: wine.id), params: { stock: { stock: 0 }, q: "Crianza", status: "active" }, headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_equal 0, wine.reload.stock
    assert_select "turbo-stream[action='replace'][target='admin-wines-results']", text: /Out of stock/
    assert_select "turbo-stream[action='replace'][target='admin-feedback']", text: /Stock updated/
    assert_equal 1, AdminAuditEvent.where(auditable: wine, action: "wine.stock_changed").count
  end

  test "invalid Turbo stock update returns an alert and leaves inventory unchanged" do
    sign_in_as(users(:admin))
    wine = wines(:rioja)

    patch stock_admin_wine_path(id: wine.id), params: { stock: { stock: -1 } }, headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :unprocessable_entity
    assert_equal 3, wine.reload.stock
    assert_select "turbo-stream[action='replace'][target='admin-feedback']", text: /stock must be a non-negative integer/
  end

  test "Turbo bulk update returns refreshed results and feedback" do
    sign_in_as(users(:admin))
    wine = wines(:rioja)

    patch bulk_update_admin_wines_path, params: { wine_ids: [ wine.id ], bulk_action: "hide", q: "Crianza", status: "active" }, headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_not wine.reload.active?
    assert_select "turbo-stream[action='replace'][target='admin-wines-results']", text: /No wines found/
    assert_select "turbo-stream[action='replace'][target='admin-feedback']", text: /Updated 1 wine/
  end

  test "invalid Turbo bulk update returns an alert without changing stock" do
    sign_in_as(users(:admin))
    wine = wines(:rioja)

    patch bulk_update_admin_wines_path, params: { wine_ids: [ wine.id ], bulk_action: "set_stock", stock: -1 }, headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :unprocessable_entity
    assert_equal 3, wine.reload.stock
    assert_select "turbo-stream[action='replace'][target='admin-feedback']", text: /stock must be a non-negative integer/
  end

  test "bulk update requires selected wines and preserves stock on invalid input" do
    sign_in_as(users(:admin))
    wine = wines(:rioja)

    patch bulk_update_admin_wines_path, params: { wine_ids: [ wine.id ], bulk_action: "set_stock", stock: -1 }

    assert_redirected_to admin_wines_path
    assert_equal 3, wine.reload.stock
    assert_empty AdminAuditEvent.where(auditable: wine, action: "wine.stock_changed")
  end

  test "edit form includes stock and update changes it transactionally" do
    sign_in_as(users(:admin))
    wine = wines(:rioja)

    get edit_admin_wine_path(id: wine.id)
    assert_select "input[name='wine[stock]'][value='3']", count: 1

    patch admin_wine_path(id: wine.id), params: { wine: valid_wine_params.merge(stock: 8) }

    assert_redirected_to admin_wines_path
    assert_equal 8, wine.reload.stock
  end

  test "invalid Turbo update preserves submitted wine values inside the form stream" do
    sign_in_as(users(:admin))
    wine = wines(:rioja)

    patch admin_wine_path(id: wine.id), params: { wine: valid_wine_params.merge(producer: "Attempted Producer", price_cents: 0) }, headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :unprocessable_entity
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_select "turbo-stream[action='replace'][target='admin-wine-form']"
    assert_select "input[name='wine[producer]'][value='Attempted Producer']"
    assert_equal "Bodega Norte", wine.reload.producer
  end

  test "customer cannot access admin mutations" do
    sign_in_as(users(:one))

    get admin_wines_path
    assert_response :forbidden
    get admin_wines_path, headers: { "Turbo-Frame" => "admin-wines-results" }
    assert_response :forbidden
    post admin_wines_path, params: { wine: valid_wine_params }
    assert_response :forbidden
    patch toggle_visibility_admin_wine_path(id: wines(:rioja).id)
    assert_response :forbidden
    patch toggle_visibility_admin_wine_path(id: wines(:rioja).id), headers: { "Accept" => "text/vnd.turbo-stream.html" }
    assert_response :forbidden
    patch bulk_update_admin_wines_path, params: { wine_ids: [ wines(:rioja).id ], bulk_action: "hide" }
    assert_response :forbidden
    patch stock_admin_wine_path(id: wines(:rioja).id), params: { stock: { stock: 4 } }, headers: { "Accept" => "text/vnd.turbo-stream.html" }
    assert_response :forbidden
  end

  test "missing wine returns not found" do
    sign_in_as(users(:admin))

    get edit_admin_wine_path(id: -1)

    assert_response :not_found
  end

  private

  def valid_wine_params
    {
      name: "New Admin Wine", producer: "Noble Cellars", slug: "new-admin-wine",
      wine_type: "Red", region: "Rioja", country: "Spain", vintage: 2022,
      price_cents: 2500, stock: 4, tasting_notes: "Plum and cedar.",
      pairing: "Lentils", occasion: "Weeknight table", visual_tone: "clay"
    }
  end
end
