class StorefrontController < ApplicationController
  allow_unauthenticated_access

  def home
    @featured_wines = Wine.with_attached_photo.available.limit(4)
  end

  def index
    FunnelEvent.track("catalog_viewed")
    @query = params[:q].to_s.strip
    requested_type = params[:type].to_s
    @selected_type = Wine::TYPES.include?(requested_type) ? requested_type : ""
    @selected_region = params[:region].to_s
    @selected_price_max = params[:price_max].to_s
    requested_availability = params[:availability].to_s
    @selected_availability = %w[available all].include?(requested_availability) ? requested_availability : "available"
    requested_sort = params[:sort].to_s
    @selected_sort = Wine::SORTS.include?(requested_sort) ? requested_sort : "name"
    @wines = Wine.filter(
      type: @selected_type, region: @selected_region, price_max: @selected_price_max,
      availability: @selected_availability, sort: @selected_sort
    ).search(@query).with_attached_photo
    region_scope = @selected_availability == "all" ? Wine.all : Wine.where("stock > 0")
    @regions = region_scope.distinct.order(:region).pluck(:region)
    respond_to do |format|
      format.html
      format.turbo_stream
    end
  end
end
