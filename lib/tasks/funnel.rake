namespace :funnel do
  desc "Report recent storefront funnel counts and step conversion rates"
  task :report, [ :days ] => :environment do |_task, args|
    days = args[:days].to_i
    days = 30 if days.zero?

    puts "Funnel events for the last #{days} days"
    FunnelEvent.funnel_report(since: days.days.ago).each do |event_name, metrics|
      conversion = if metrics[:conversion_rate]
        "#{metrics[:conversion_rate]}% from previous step"
      elsif event_name == FunnelEvent::EVENT_NAMES.first
        "entry step"
      else
        "n/a (no previous events)"
      end
      puts format("%-18s %4d  (%s)", event_name, metrics[:count], conversion)
    end
  end
end
