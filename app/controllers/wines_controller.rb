class WinesController < ApplicationController
  def show
    @wine = Wine.find_by(slug: params[:id])
    head :not_found unless @wine
  end
end
