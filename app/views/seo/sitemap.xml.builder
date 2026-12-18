xml.instruct!
xml.urlset xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9" do
  xml.url { xml.loc root_url }
  xml.url { xml.loc wines_url }
  xml.url { xml.loc journal_url }
  @journal_articles.each do |article|
    xml.url do
      xml.loc journal_article_url(id: article)
      xml.lastmod article.updated_at.utc.iso8601
    end
  end
  @wines.each do |wine|
    xml.url do
      xml.loc wine_url(id: wine)
      xml.lastmod wine.updated_at.utc.iso8601
    end
  end
end
