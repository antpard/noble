class CartController < ApplicationController
  allow_unauthenticated_access

  before_action :load_cart

  def show
    FunnelEvent.track("cart_viewed")
    @unavailable_items = @cart.unavailable_items
  end

  def add
    wine = Wine.find_by(id: params[:wine_id])
    return redirect_to wines_path, alert: I18n.t("errors.cart_bottle_unavailable") unless wine

    quantity = parse_quantity(params[:quantity])
    return redirect_to wines_path, alert: I18n.t("errors.quantity_minimum") unless quantity

    @cart.add(wine, quantity)
    persist_cart
    FunnelEvent.track("cart_item_added")
    respond_to do |format|
      format.html { redirect_to cart_path, notice: I18n.t("errors.bottle_added") }
      format.turbo_stream { flash.now[:notice] = I18n.t("errors.bottle_added"); prepare_cart_stream; render :update }
    end
  end

  def update
    wine = find_wine
    return redirect_to cart_path unless wine

    quantity = parse_quantity(params[:quantity])
    return redirect_to cart_path, alert: I18n.t("errors.quantity_minimum") unless quantity

    @cart.update(wine, quantity)
    persist_cart
    notice = quantity > wine.stock ? I18n.t("ui.stock_adjusted", count: wine.stock) : I18n.t("ui.table_updated")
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
      format.html { redirect_to cart_path, notice: I18n.t("errors.bottle_removed") }
      format.turbo_stream { flash.now[:notice] = I18n.t("errors.bottle_removed") ; prepare_cart_stream; render :update }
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
