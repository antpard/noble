class StripeWebhookEvent < ApplicationRecord
  belongs_to :order, optional: true

  PROCESSING_STATUSES = %w[pending processed ignored].freeze

  validates :stripe_event_id, :event_type, presence: true
  validates :processing_status, inclusion: { in: PROCESSING_STATUSES }
end
