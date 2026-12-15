class AdminAuditEvent < ApplicationRecord
  ACTIONS = %w[
    wine.created wine.updated wine.stock_changed wine.visibility_changed order.status_changed
    journal_article.created journal_article.updated journal_article.deleted
  ].freeze

  belongs_to :user
  belongs_to :auditable, polymorphic: true

  validates :action, inclusion: { in: ACTIONS }
  validate :snapshots_are_hashes

  before_update { raise ActiveRecord::ReadOnlyRecord, "audit events are immutable" }
  before_destroy { raise ActiveRecord::ReadOnlyRecord, "audit events are immutable" }

  def self.record!(actor:, action:, record:, before:, after:)
    raise ArgumentError, "audit actor must be an admin" unless actor&.admin?
    raise ArgumentError, "audit action is not allowed" unless ACTIONS.include?(action.to_s)
    raise ArgumentError, "auditable record must be persisted" unless record&.persisted?

    create!(user: actor, action: action, auditable: record, before_data: before.to_h.stringify_keys, after_data: after.to_h.stringify_keys, created_at: Time.current)
  end

  private

  def snapshots_are_hashes
    errors.add(:before_data, "must be a hash") unless before_data.is_a?(Hash)
    errors.add(:after_data, "must be a hash") unless after_data.is_a?(Hash)
  end
end
