require "test_helper"

class AdminAuditEventTest < ActiveSupport::TestCase
  test "records an allowed event for an admin actor" do
    wine = wines(:rioja)

    event = AdminAuditEvent.record!(actor: users(:admin), action: "wine.stock_changed", record: wine, before: { stock: 3 }, after: { stock: 8 })

    assert_equal users(:admin), event.user
    assert_equal "wine.stock_changed", event.action
    assert_equal "Wine", event.auditable_type
    assert_equal wine.id, event.auditable_id
    assert_equal({ "stock" => 3 }, event.before_data)
    assert_equal({ "stock" => 8 }, event.after_data)
  end

  test "rejects non-admin actors and unknown actions" do
    assert_raises(ArgumentError) { AdminAuditEvent.record!(actor: users(:one), action: "wine.updated", record: wines(:rioja), before: {}, after: {}) }
    assert_raises(ArgumentError) { AdminAuditEvent.record!(actor: users(:admin), action: "user.password_changed", record: wines(:rioja), before: {}, after: {}) }
  end

  test "requires a persisted record" do
    wine = Wine.new

    assert_raises(ArgumentError) { AdminAuditEvent.record!(actor: users(:admin), action: "wine.created", record: wine, before: {}, after: {}) }
  end
end
