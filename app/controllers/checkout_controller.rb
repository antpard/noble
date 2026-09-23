class CheckoutController < ApplicationController
  before_action :load_cart

  def show
    return redirect_to wines_path if @cart.empty?

    @order = Order.new
  end

  def create
    return redirect_to cart_path if @cart.empty?

    @order = Order.new(order_params)
    unless @order.valid?
      return render :show, status: :unprocessable_entity
    end

    order = Order.transaction do
      persisted_order = Order.create!(
        reference: "NBL-#{SecureRandom.hex(3).upcase}",
        **order_attributes.to_h.symbolize_keys,
        subtotal_cents: @cart.subtotal_cents
      )
      @cart.items.each do |item|
        persisted_order.items.create!(
          wine: item.wine,
          name: item.wine.name,
          producer: item.wine.producer,
          quantity: item.quantity,
          unit_price_cents: item.wine.price_cents,
          line_total_cents: item.line_total_cents
        )
      end
      persisted_order
    end
    session.delete("cart")
    redirect_to order_confirmation_path(order.reference)
  end

  private

  def load_cart
    state = { "cart" => (session["cart"] || {}).dup }
    @cart = Cart.new(state)
  end

  def order_params
    params.expect(order: %i[name email phone address city postal_code delivery_method])
  end

  def order_attributes
    order_params.to_h
  end

end
