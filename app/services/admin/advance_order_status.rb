module Admin
  class AdvanceOrderStatus
    def self.call!(actor:, order:, target_status:)
      Order.transaction do
        order.lock!
        before = order.status
        order.advance_to!(target_status)
        AdminAuditEvent.record!(
          actor:, action: "order.status_changed", record: order,
          before: { status: before }, after: { status: order.status }
        )
      end

      order
    end
  end
end
