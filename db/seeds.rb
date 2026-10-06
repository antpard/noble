# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

wines = [
  { name: "Crianza de la Tierra", producer: "Bodega Norte", slug: "crianza-de-la-tierra", wine_type: "Red", region: "Rioja", country: "Spain", vintage: 2021, price_cents: 1850, stock: 18, tasting_notes: "Cherry, cedar, and a gentle mineral finish.", pairing: "Mushroom rice and grilled vegetables", occasion: "Weeknight table", visual_tone: "clay" },
  { name: "Limestone Current", producer: "Maison Lune", slug: "limestone-current", wine_type: "White", region: "Loire", country: "France", vintage: 2023, price_cents: 2200, stock: 12, tasting_notes: "Citrus, white flowers, and a bright mineral finish.", pairing: "Goat cheese and green herbs", occasion: "Long lunch", visual_tone: "sage" },
  { name: "Sunset on the Terrace", producer: "Casa Sol", slug: "sunset-on-the-terrace", wine_type: "Rosé", region: "Provence", country: "France", vintage: 2023, price_cents: 1950, stock: 15, tasting_notes: "Wild strawberry, peach skin, and a dry finish.", pairing: "Tomato tart and grilled prawns", occasion: "Golden-hour drinks", visual_tone: "coral" },
  { name: "Midnight Petal", producer: "Vigna Alta", slug: "midnight-petal", wine_type: "Sparkling", region: "Veneto", country: "Italy", vintage: 2022, price_cents: 2800, stock: 8, tasting_notes: "Pear, brioche, and fine persistent bubbles.", pairing: "Fried vegetables and citrus desserts", occasion: "A small celebration", visual_tone: "plum" },
  { name: "Nocturne Orange", producer: "Luna Cellars", slug: "nocturne-orange", wine_type: "Orange", region: "Catalonia", country: "Spain", vintage: 2022, price_cents: 2400, stock: 0, tasting_notes: "Apricot skin, tea, and a dry herbal edge.", pairing: "Roasted squash and aged cheese", occasion: "Slow Sunday cooking", visual_tone: "apricot" },
  { name: "Granite & Smoke", producer: "Domaine Vieux", slug: "granite-and-smoke", wine_type: "Red", region: "Douro", country: "Portugal", vintage: 2020, price_cents: 3100, stock: 7, tasting_notes: "Black plum, graphite, and baking spice.", pairing: "Charred aubergine and slow-cooked beans", occasion: "Dinner with depth", visual_tone: "ink" },
  { name: "Alba Meadow", producer: "Tenuta Alba", slug: "alba-meadow", wine_type: "White", region: "Piedmont", country: "Italy", vintage: 2023, price_cents: 1700, stock: 20, tasting_notes: "Green apple, almond blossom, and soft salinity.", pairing: "Risotto and roasted fennel", occasion: "A bright first course", visual_tone: "butter" },
  { name: "Quiet Geometry", producer: "Field Notes", slug: "quiet-geometry", wine_type: "Orange", region: "Styria", country: "Austria", vintage: 2021, price_cents: 3600, stock: 5, tasting_notes: "Dried apricot, chamomile, and gentle tannin.", pairing: "Spiced lentils and hard cheese", occasion: "An adventurous table", visual_tone: "ochre" }
]

photo_files = {
  "crianza-de-la-tierra" => "crianza-de-la-tierra.png",
  "limestone-current" => "limestone-current.png",
  "sunset-on-the-terrace" => "sunset-on-the-terrace.png",
  "midnight-petal" => "midnight-petal.png",
  "nocturne-orange" => "nocturne-orange.png",
  "granite-and-smoke" => "granite-and-smoke.png",
  "alba-meadow" => "alba-meadow.png",
  "quiet-geometry" => "quiet-geometry.png"
}

wines.each do |attributes|
  wine = Wine.find_or_initialize_by(slug: attributes[:slug])
  wine.update!(attributes)
  if wine.photo.attached?
    next if wine.photo.blob.service.exist?(wine.photo.blob.key)

    wine.photo.purge
  end

  filename = photo_files.fetch(wine.slug)
  wine.photo.attach(io: File.open(Rails.root.join("app/assets/images/wines", filename)), filename:, content_type: "image/png", identify: false)
end
