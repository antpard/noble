class SeoController < ApplicationController
  allow_unauthenticated_access

  def robots
    render plain: <<~ROBOTS, content_type: "text/plain"
      User-agent: *
      Allow: /
      Disallow: /cart
      Disallow: /checkout
      Disallow: /orders
      Sitemap: #{sitemap_url}
    ROBOTS
  end

  def sitemap
    @wines = Wine.published.order(updated_at: :desc)
    @journal_articles = JournalArticle.published
    render formats: :xml
  end

  private

  def sitemap_url
    "#{request.base_url}#{sitemap_path}"
  end
end
