require "test_helper"

class AdminAuditEventsControllerTest < ActionDispatch::IntegrationTest
  test "admin can review recent activity" do
    admin = users(:admin)
    wine = wines(:rioja)
    AdminAuditEvent.record!(actor: admin, action: "wine.stock_changed", record: wine, before: { stock: 2 }, after: { stock: 3 })

    sign_in_as(admin)
    get admin_audit_events_path

    assert_response :success
    assert_select "[data-admin-page-header] h1", text: "Activity"
    assert_select "form[data-admin-filter-card]"
    assert_select "form[data-admin-filter-card][data-turbo-frame='admin-audit-events-results']"
    assert_select "form .input, form .select"
    assert_select "form .btn"
    assert_select "[data-admin-audit-event] .badge"
    assert_select ".card"
    assert_select "[data-admin-audit-event]", count: 1
    assert_select "[data-admin-audit-event]", text: /Wine stock changed/
    assert_select "[data-admin-audit-event]", text: /#{admin.email_address}/
    assert_select "[data-admin-audit-event]", text: /Wine Crianza de la Tierra/
    assert_select "[data-admin-audit-event]", text: /stock/
    assert_select "[data-admin-audit-event]", text: /2.*3/
  end

  test "activity frame request returns filtered results and keeps pagination parameters" do
    admin = users(:admin)
    wine = wines(:rioja)
    101.times do |index|
      AdminAuditEvent.record!(actor: admin, action: "wine.stock_changed", record: wine, before: { stock: index }, after: { stock: index + 1 })
    end
    sign_in_as(admin)

    get admin_audit_events_path, params: { event_action: "wine.stock_changed", auditable_type: "Wine", auditable_id: wine.id, page: 2 }, headers: { "Turbo-Frame" => "admin-audit-events-results" }

    assert_response :success
    assert_select "turbo-frame#admin-audit-events-results[data-turbo-action='advance'] [data-admin-audit-event]", count: 1
    assert_select "turbo-frame#admin-audit-events-results [data-admin-pagination] a[href*='event_action=wine.stock_changed'][href*='auditable_type=Wine'][href*='auditable_id=#{wine.id}'][href*='page=1']"
  end

  test "admin sees an explicit empty state for an activity filter with no results" do
    sign_in_as(users(:admin))

    get admin_audit_events_path, params: { event_action: "order.status_changed" }

    assert_response :success
    assert_select "[data-admin-empty-state].card", text: /No activity found/
  end

  test "admin can filter activity by action and ignores invalid filters" do
    admin = users(:admin)
    wine = wines(:rioja)
    AdminAuditEvent.record!(actor: admin, action: "wine.stock_changed", record: wine, before: { stock: 2 }, after: { stock: 3 })
    AdminAuditEvent.record!(actor: admin, action: "wine.visibility_changed", record: wine, before: { active: true }, after: { active: false })

    sign_in_as(admin)
    get admin_audit_events_path, params: { event_action: "wine.stock_changed", user_id: "not-a-user", from: "invalid" }

    assert_response :success
    assert_select "[data-admin-audit-event]", count: 1
    assert_select "[data-admin-audit-event]", text: /Wine stock changed/
    assert_select "[data-admin-date-picker] input[name='from'][value='invalid']", count: 0
    assert_select "[data-admin-date-picker] input[name='from']", count: 1
  end

  test "admin can paginate through the complete filtered activity history" do
    admin = users(:admin)
    wine = wines(:rioja)
    101.times do |index|
      AdminAuditEvent.record!(actor: admin, action: "wine.stock_changed", record: wine, before: { stock: index }, after: { stock: index + 1 })
    end
    sign_in_as(admin)

    get admin_audit_events_path, params: { auditable_type: "Wine", auditable_id: wine.id, event_action: "wine.stock_changed", page: 2 }

    assert_response :success
    assert_select "[data-admin-audit-event]", count: 1
    assert_select "[data-admin-audit-events]", text: /101 events/
    assert_select "[data-admin-pagination]", text: /Page 2 of 2/
    assert_select "[data-admin-pagination] a[href*='auditable_type=Wine'][href*='auditable_id=#{wine.id}'][href*='event_action=wine.stock_changed'][href*='page=1']"
  end

  test "admin can scope activity to a wine and deleted subjects retain their snapshot label" do
    admin = users(:admin)
    wine = wines(:rioja)
    wine_id = wine.id
    AdminAuditEvent.record!(actor: admin, action: "wine.stock_changed", record: wine, before: { stock: 2 }, after: { stock: 3 })
    wine.destroy!
    sign_in_as(admin)

    get admin_audit_events_path, params: { auditable_type: "Wine", auditable_id: wine_id }

    assert_response :success
    assert_select "[data-admin-subject-scope]", text: /Wine ##{wine_id}/
    assert_select "[data-admin-audit-event]", count: 1
    assert_select "[data-admin-audit-event]", text: /Deleted Wine ##{wine_id}/
    assert_select "[data-admin-audit-event]", text: /2.*3/
  end

  test "invalid activity subject filters are ignored safely" do
    admin = users(:admin)
    AdminAuditEvent.record!(actor: admin, action: "wine.stock_changed", record: wines(:rioja), before: { stock: 2 }, after: { stock: 3 })
    sign_in_as(admin)

    get admin_audit_events_path, params: { auditable_type: "User", auditable_id: "not-an-id" }

    assert_response :success
    assert_select "[data-admin-audit-event]", count: 1
    assert_select "[data-admin-subject-scope]", count: 0
  end

  test "customer cannot review activity" do
    sign_in_as(users(:one))

    get admin_audit_events_path

    assert_response :forbidden

    get admin_audit_events_path, headers: { "Turbo-Frame" => "admin-audit-events-results" }

    assert_response :forbidden
  end
end
