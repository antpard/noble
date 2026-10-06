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
    assert_select "form.admin-filter-bar"
    assert_select "form .input, form .select"
    assert_select "form .btn"
    assert_select "[data-admin-status-badge].badge"
    assert_select ".card"
    assert_select "[data-admin-audit-event]", count: 1
    assert_select "[data-admin-audit-event]", text: /Wine stock changed/
    assert_select "[data-admin-audit-event]", text: /#{admin.email_address}/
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
  end

  test "customer cannot review activity" do
    sign_in_as(users(:one))

    get admin_audit_events_path

    assert_response :forbidden
  end
end
