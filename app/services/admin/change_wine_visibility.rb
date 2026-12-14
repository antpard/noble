module Admin
  class ChangeWineVisibility
    def self.call!(actor:, wine:, active:)
      Wine.transaction do
        wine.lock!
        before = wine.active?
        wine.update!(active:)
        record_change!(actor:, wine:, before:)
      end

      wine
    end

    def self.toggle!(actor:, wine:)
      Wine.transaction do
        wine.lock!
        before = wine.active?
        wine.update!(active: !before)
        record_change!(actor:, wine:, before:)
      end

      wine
    end

    def self.record_change!(actor:, wine:, before:)
      AdminAuditEvent.record!(
        actor:, action: "wine.visibility_changed", record: wine,
        before: { active: before }, after: { active: wine.active? }
      )
    end
    private_class_method :record_change!
  end
end
