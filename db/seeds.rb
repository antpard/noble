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
  { name: "Quiet Geometry", producer: "Field Notes", slug: "quiet-geometry", wine_type: "Orange", region: "Styria", country: "Austria", vintage: 2021, price_cents: 3600, stock: 5, tasting_notes: "Dried apricot, chamomile, and gentle tannin.", pairing: "Spiced lentils and hard cheese", occasion: "An adventurous table", visual_tone: "ochre" },
  { name: "Valle Seco", producer: "Viñedos del Ruedo", slug: "valle-seco", wine_type: "White", region: "Rueda", country: "Spain", vintage: 2023, price_cents: 1900, stock: 15, tasting_notes: "Pale straw with fresh citrus, green apple and a crisp, stony finish.", pairing: "Tapas, olives and grilled white fish", occasion: "Easy aperitif", visual_tone: "wheat" },
  { name: "Picos Altos", producer: "Bodega Picos", slug: "picos-altos", wine_type: "Red", region: "Ribera del Duero", country: "Spain", vintage: 2020, price_cents: 3200, stock: 10, tasting_notes: "Dark berries, cedar, tobacco and fine-grained tannins.", pairing: "Roasted lamb, wild mushrooms and aged cheese", occasion: "Special dinner", visual_tone: "ink" },
  { name: "Flor de Costa", producer: "Costa Viva", slug: "flor-de-costa", wine_type: "Rosé", region: "Navarra", country: "Spain", vintage: 2023, price_cents: 1700, stock: 24, tasting_notes: "Bright strawberry, raspberry and a clean, dry finish.", pairing: "Gazpacho, rice salads and charred prawns", occasion: "Sunny lunch", visual_tone: "coral" },
  { name: "Bruma Brut", producer: "Cava Bruma", slug: "bruma-brut", wine_type: "Sparkling", region: "Penedès", country: "Spain", vintage: 2022, price_cents: 2400, stock: 12, tasting_notes: "Green apple, lemon peel, brioche and fine bubbles.", pairing: "Oysters, croquettes and almond pastries", occasion: "Celebration", visual_tone: "butter" },
  { name: "Raíces Naranjas", producer: "Adegas Raíces", slug: "raices-naranjas", wine_type: "Orange", region: "Ribeiro", country: "Spain", vintage: 2021, price_cents: 2600, stock: 6, tasting_notes: "Dried apricot, orange peel, chamomile and gentle tannins.", pairing: "Spiced vegetables, tofu and hard cheeses", occasion: "Adventurous table", visual_tone: "apricot" },
  { name: "Côte Sombre", producer: "Domaine des Collines", slug: "cote-sombre", wine_type: "Red", region: "Languedoc", country: "France", vintage: 2022, price_cents: 2100, stock: 16, tasting_notes: "Black cherry, herbs de Provence, pepper and supple tannins.", pairing: "Grilled sausages, ratatouille and lentils", occasion: "Casual dinner", visual_tone: "clay" },
  { name: "Garten Weiss", producer: "Weingut Garten", slug: "garten-weiss", wine_type: "White", region: "Mosel", country: "Germany", vintage: 2023, price_cents: 1900, stock: 18, tasting_notes: "Ripe pear, white peach, slate minerality and bright acidity.", pairing: "Asparagus, trout and mild cheeses", occasion: "Spring table", visual_tone: "sage" },
  { name: "Rosa di Collina", producer: "Agricola Collina", slug: "rosa-di-collina", wine_type: "Rosé", region: "Abruzzo", country: "Italy", vintage: 2023, price_cents: 1800, stock: 14, tasting_notes: "Wild cherry, citrus zest and a fresh, savoury finish.", pairing: "Seafood pasta, bruschetta and roasted peppers", occasion: "Al fresco", visual_tone: "coral" },
  { name: "Solstizio", producer: "Cantina Solstizio", slug: "solstizio", wine_type: "Sparkling", region: "Trentino", country: "Italy", vintage: 2021, price_cents: 2900, stock: 7, tasting_notes: "Golden apple, hazelnut, brioche and persistent bubbles.", pairing: "Risotto, fried vegetables and fruit tarts", occasion: "Small celebration", visual_tone: "plum" },
  { name: "Amanecer Dorado", producer: "Adegas Amanecer", slug: "amanecer-dorado", wine_type: "White", region: "Galicia", country: "Spain", vintage: 2023, price_cents: 2000, stock: 22, tasting_notes: "Lime, white flowers, sea spray and a zesty finish.", pairing: "Galician octopus, mussels and leafy salads", occasion: "Coastal feast", visual_tone: "butter" },
  { name: "Ladera de Niebla", producer: "Viñas del Alto", slug: "ladera-de-niebla", wine_type: "Red", region: "Bierzo", country: "Spain", vintage: 2022, price_cents: 2350, stock: 11, tasting_notes: "Red cherry, wild herbs and a fresh mineral finish, with fine, gentle tannins.", pairing: "Roast chicken, lentils and grilled mushrooms", occasion: "A relaxed Sunday lunch", visual_tone: "clay" },
  { name: "Piedra de Sal", producer: "Casa del Saladar", slug: "piedra-de-sal", wine_type: "Red", region: "Jumilla", country: "Spain", vintage: 2021, price_cents: 2150, stock: 9, tasting_notes: "Ripe blackberry, thyme and warm spice meet a savoury, rounded finish.", pairing: "Smoky aubergine, lamb skewers and Manchego", occasion: "A generous dinner", visual_tone: "ink" },
  { name: "Brisa de Arousa", producer: "Adega Brisa", slug: "brisa-de-arousa", wine_type: "White", region: "Rías Baixas", country: "Spain", vintage: 2024, price_cents: 2250, stock: 16, tasting_notes: "Lemon zest, green pear and coastal herbs, lifted by crisp acidity.", pairing: "Clams, mussels and herb-dressed potatoes", occasion: "A bright seaside lunch", visual_tone: "sage" },
  { name: "Lluvia Menuda", producer: "Bodega Lur", slug: "lluvia-menuda", wine_type: "White", region: "Getariako Txakolina", country: "Spain", vintage: 2024, price_cents: 2100, stock: 13, tasting_notes: "Green apple, citrus and a light saline edge make for a brisk, refreshing sip.", pairing: "Anchovies, fried fish and salty snacks", occasion: "An easy aperitif", visual_tone: "wheat" },
  { name: "Tarde de Garnacha", producer: "Viñedos del Cierzo", slug: "tarde-de-garnacha", wine_type: "Rosé", region: "Campo de Borja", country: "Spain", vintage: 2024, price_cents: 1850, stock: 18, tasting_notes: "Wild strawberry, pink grapefruit and a dry finish with a hint of white pepper.", pairing: "Tomato salad, grilled vegetables and prawns", occasion: "A long terrace lunch", visual_tone: "coral" },
  { name: "Canto de Pizarra", producer: "Paraje Umbrío", slug: "canto-de-pizarra", wine_type: "Red", region: "Priorat", country: "Spain", vintage: 2021, price_cents: 3950, stock: 6, tasting_notes: "Dark plum, blackberry and dried rosemary, carried by a long slate-like finish.", pairing: "Slow-cooked beans, braised beef and aged cheese", occasion: "A special evening", visual_tone: "plum" }
]

photo_files = {
  "crianza-de-la-tierra" => "crianza-de-la-tierra.png",
  "limestone-current" => "limestone-current.png",
  "sunset-on-the-terrace" => "sunset-on-the-terrace.png",
  "midnight-petal" => "midnight-petal.png",
  "nocturne-orange" => "nocturne-orange.png",
  "granite-and-smoke" => "granite-and-smoke.png",
  "alba-meadow" => "alba-meadow.png",
  "quiet-geometry" => "quiet-geometry.png",
  "valle-seco" => "valle-seco.png",
  "picos-altos" => "picos-altos.png",
  "flor-de-costa" => "flor-de-costa.png",
  "bruma-brut" => "bruma-brut.png",
  "raices-naranjas" => "raices-naranjas.png",
  "cote-sombre" => "cote-sombre.png",
  "garten-weiss" => "garten-weiss.png",
  "rosa-di-collina" => "rosa-di-collina.png",
  "solstizio" => "solstizio.png",
  "amanecer-dorado" => "amanecer-dorado.png"
}

wines.each do |attributes|
  wine = Wine.find_or_initialize_by(slug: attributes[:slug])
  wine.update!(attributes)
  if wine.photo.attached?
    next if wine.photo.blob.service.exist?(wine.photo.blob.key)

    wine.photo.purge
  end

  filename = photo_files[wine.slug]
  next unless filename

  wine.photo.attach(io: File.open(Rails.root.join("app/assets/images/wines", filename)), filename:, content_type: "image/png", identify: false)
end

journal_articles = [
  {
    title: "A little salt air in every glass",
    slug: "a-little-salt-air-in-every-glass",
    category: "Places & people",
    excerpt: "Along Spain's Atlantic edge, bright, coastal wines make a natural companion to the simplest seafood lunch.",
    body: <<~BODY,
      The best seaside lunches rarely need much planning. A plate of good anchovies, a bowl of clams, potatoes still warm from the pan: the sea has already done most of the work.

      In Galicia, vines grow beneath a sky that seems to change its mind by the hour. Rain, wind and Atlantic light leave their mark on wines with a brisk, salty freshness. They are made to be poured generously, while the food is still arriving.

      Put the bottle in an ice bucket, bring out whatever is good at the market, and let lunch take the time it takes. A lively white from Rías Baixas or Ribeiro will meet shellfish beautifully, but the best pairing is often the next bite.

      This is wine at its most companionable: rooted in a place, easy at the table, and better for being shared.
    BODY
    published_at: Time.zone.parse("2026-10-12 10:00")
  },
  {
    title: "The generous art of opening the right bottle",
    slug: "the-generous-art-of-opening-the-right-bottle",
    category: "At the table",
    excerpt: "A relaxed guide to choosing wine for dinner, without turning a lovely meal into a test you have to pass.",
    body: <<~BODY,
      Choosing a bottle can feel like a small performance: remember the grape, the region, the vintage, the rules. At home, you can leave the performance behind. Start with the food and the feeling you want around the table.

      For a bright, salty first course, reach for a fresh white or sparkling wine. Slow-cooked beans, roast vegetables and mushrooms welcome a red with gentle tannins. A dry rosé is an excellent bridge when dinner includes a little of everything.

      Temperature matters more than ceremony. A light red can spend a short while in the fridge; a white tastes more expressive when it is cool rather than icy. Open the bottle as people arrive and give it a little air while you finish cooking.

      Most of all, choose something you want to drink. The right bottle is the one that makes everyone settle in for another story.
    BODY
    published_at: Time.zone.parse("2026-10-19 10:00")
  },
  {
    title: "Small growers, big sense of place",
    slug: "small-growers-big-sense-of-place",
    category: "Behind the bottle",
    excerpt: "Why the people tending a vineyard can tell you as much about a wine as the name of its region.",
    body: <<~BODY,
      A region gives a wine its backdrop: the weather, the soils, the local grapes and the habits built over generations. But a grower gives that place a voice.

      Small producers spend their days noticing details that are easy to miss from a map. Which slope holds the morning sun? Where does the rain linger after a storm? When is the fruit ready to taste like itself? Their answers shape the wine long before it reaches the cellar.

      That attention often makes for bottles that feel particular rather than polished into sameness. One vintage may carry a little more freshness, another a deeper savoury edge. The variation is part of the pleasure: a record of a season and the people who worked through it.

      When we look for a wine, we ask who made it and what they care about. The bottle is more interesting when you can picture the hands, the hillside and the choices behind it.
    BODY
    published_at: Time.zone.parse("2026-10-26 10:00")
  }
]

journal_articles.each do |attributes|
  article = JournalArticle.find_or_initialize_by(slug: attributes[:slug])
  article.update!(attributes)
end
