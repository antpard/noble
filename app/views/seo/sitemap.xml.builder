xml.instruct!
xml.urlset xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9" do
  xml.url { xml.loc root_url }
  xml.url { xml.loc wines_url }
  @wines.each do |wine|
    xml.url { xml.loc wine_url(wine) }
  end
end
