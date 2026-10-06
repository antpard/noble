class WinesController < ApplicationController
  allow_unauthenticated_access

  def show
    @wine = Wine.with_attached_photo.published.find_by(slug: params[:id])
    head :not_found unless @wine
    FunnelEvent.track("product_viewed") if @wine
    @related_wines = @wine.related.with_attached_photo if @wine
  end
end
