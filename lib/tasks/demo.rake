namespace :demo do
  desc "Reset development-only order scenarios for manual review"
  task reset: :environment do
    DemoData.reset!
    puts "Reset #{DemoData::SCENARIOS.length} demo orders."
  end
end
