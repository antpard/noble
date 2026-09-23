class CartController < ApplicationController
  before_action :load_cart

  def show
    FunnelEvent.track("cart_viewed")
    @unavailable_items = @cart.unavailable_items
  end

  def add
    wine = Wine.find_by(id: params[:wine_id])
    return redirect_to wines_path, alert: "That bottle is no longer available." unless wine

    @cart.add(wine, params[:quantity])
    persist_cart
    redirect_to cart_path, notice: "Bottle added to your table."
  end

  def update
    wine = find_wine
    return redirect_to cart_path unless wine

    @cart.update(wine, params[:quantity])
    persist_cart
    redirect_to cart_path, notice: "Your table has been updated."
  end

  def remove
    wine = find_wine
    @cart.remove(wine) if wine
    persist_cart
    redirect_to cart_path
  end

  private

  def load_cart
    raw_session = request.get_header("rack.session")
    cart_state = raw_session["cart"] || {}
    state = {}
    state["cart"] = cart_state.dup
    @cart = Cart.new(state)
  end

  def persist_cart
    session["cart"] = @cart.state["cart"]
  end

  def find_wine
    Wine.find_by(id: params[:id]) || Wine.find_by(slug: params[:id])
  end
end
