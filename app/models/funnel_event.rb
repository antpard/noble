class FunnelEvent < ApplicationRecord
  EVENT_NAMES = %w[catalog_viewed cart_viewed checkout_viewed order_completed].freeze

  validates :event_name, inclusion: { in: EVENT_NAMES }

  def self.track(event_name)
    raise ArgumentError, "Unsupported funnel event: #{event_name}" unless EVENT_NAMES.include?(event_name)

    create!(event_name:)
  end

  def self.counts(since: 30.days.ago)
    where("created_at >= ?", since).group(:event_name).count
  end
end
