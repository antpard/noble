class JournalController < ApplicationController
  allow_unauthenticated_access

  def index
    @articles = JournalArticle.published
  end

  def show
    @article = JournalArticle.published.find_by!(slug: params[:id])
    @related_wines = Wine.available.limit(3)
  end
end
