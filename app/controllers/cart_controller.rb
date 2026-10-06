class CartController < ApplicationController
  allow_unauthenticated_access

  before_action :load_cart

  def show
    FunnelEvent.track("cart_viewed")
    @unavailable_items = @cart.unavailable_items
  end

  def add
    wine = Wine.find_by(id: params[:wine_id])
    return redirect_to wines_path, alert: "That bottle is no longer available." unless wine

    quantity = parse_quantity(params[:quantity])
    return redirect_to wines_path, alert: "Quantity must be at least 1." unless quantity

    @cart.add(wine, quantity)
    persist_cart
    FunnelEvent.track("cart_item_added")
    respond_to do |format|
      format.html { redirect_to cart_path, notice: "Bottle added to your table." }
      format.turbo_stream { flash.now[:notice] = "Bottle added to your table."; prepare_cart_stream; render :update }
    end
  end

  def update
    wine = find_wine
    return redirect_to cart_path unless wine

    quantity = parse_quantity(params[:quantity])
    return redirect_to cart_path, alert: "Quantity must be at least 1." unless quantity

    @cart.update(wine, quantity)
    persist_cart
    notice = quantity > wine.stock ? "Only #{wine.stock} available; quantity adjusted." : "Your table has been updated."
    respond_to do |format|
      format.html { redirect_to cart_path, notice: }
      format.turbo_stream { flash.now[:notice] = notice; prepare_cart_stream; render :update }
    end
  end

  def remove
    wine = find_wine
    @cart.remove(wine) if wine
    persist_cart
    respond_to do |format|
      format.html { redirect_to cart_path, notice: "Bottle removed from your table." }
      format.turbo_stream { flash.now[:notice] = "Bottle removed from your table."; prepare_cart_stream; render :update }
    end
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

  def prepare_cart_stream
    @unavailable_items = @cart.unavailable_items
  end

  def find_wine
    Wine.find_by(id: params[:id]) || Wine.find_by(slug: params[:id])
  end

  def parse_quantity(quantity)
    parsed = Integer(quantity, exception: false)
    parsed if parsed&.positive?
  end
end
