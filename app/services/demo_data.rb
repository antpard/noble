class DemoData
  SCENARIOS = [
    { reference: "NBL-DEMO-RECEIVED", status: "received", name: "Demo Received" },
    { reference: "NBL-DEMO-PREPARING", status: "preparing", name: "Demo Preparing" },
    { reference: "NBL-DEMO-SHIPPED", status: "shipped", name: "Demo Shipped" }
  ].freeze

  def self.reset!(development: Rails.env.development?)
    raise "Demo data is available only in development" unless development

    wine = Wine.available.first || Wine.first
    raise "Seed the catalog before creating demo data" unless wine

    SCENARIOS.each do |scenario|
      order = Order.find_or_initialize_by(reference: scenario.fetch(:reference))
      order.assign_attributes(
        name: scenario.fetch(:name), email: "demo@example.com", phone: "+34 600 000 000",
        address: "Calle del Vino 7", city: "Madrid", postal_code: "28001",
        delivery_method: "standard", subtotal_cents: wine.price_cents, status: scenario.fetch(:status)
      )
      order.save!
      OrderItem.where(order:).delete_all
      OrderItem.create!(
        order:, wine:, name: wine.name, producer: wine.producer, quantity: 1,
        unit_price_cents: wine.price_cents, line_total_cents: wine.price_cents
      )
    end
  end
end
