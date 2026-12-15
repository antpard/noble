module Admin
  class AdjustWineStock
    def self.call!(actor:, wine:, value:)
      Wine.transaction do
        wine.lock!
        before = wine.stock
        wine.adjust_stock!(value)
        AdminAuditEvent.record!(
          actor:, action: "wine.stock_changed", record: wine,
          before: { stock: before }, after: { stock: wine.stock }
        )
      end

      wine
    end
  end
end
