class FunnelEvent < ApplicationRecord
  EVENT_NAMES = %w[catalog_viewed product_viewed cart_item_added cart_viewed checkout_viewed order_completed].freeze

  validates :event_name, inclusion: { in: EVENT_NAMES }

  def self.track(event_name)
    raise ArgumentError, "Unsupported funnel event: #{event_name}" unless EVENT_NAMES.include?(event_name)

    create!(event_name:)
  end

  def self.counts(since: 30.days.ago, until_time: Time.current)
    where(created_at: since...until_time).group(:event_name).count
  end

  def self.funnel_report(since: 30.days.ago, until_time: Time.current)
    counts = self.counts(since:, until_time:)

    EVENT_NAMES.each_with_index.to_h do |event_name, index|
      previous_count = index.zero? ? nil : counts.fetch(EVENT_NAMES[index - 1], 0)
      conversion_rate = if previous_count.nil? || previous_count.zero?
        nil
      else
        (counts.fetch(event_name, 0).fdiv(previous_count) * 100).round(1)
      end
      inconsistent = index.positive? && counts.fetch(event_name, 0) > previous_count

      [ event_name, { count: counts.fetch(event_name, 0), conversion_rate:, inconsistent: } ]
    end
  end
end
