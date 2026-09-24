class WinesController < ApplicationController
  allow_unauthenticated_access

  def show
    @wine = Wine.published.find_by(slug: params[:id])
    head :not_found unless @wine
    FunnelEvent.track("product_viewed") if @wine
    @related_wines = @wine.related if @wine
  end
end
