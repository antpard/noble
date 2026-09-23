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

    reference = "NBL-#{SecureRandom.hex(3).upcase}"
    session["order_confirmation"] = {
      "reference" => reference,
      "order" => order_attributes,
      "items" => @cart.items.map { |item| confirmation_item(item) },
      "subtotal_cents" => @cart.subtotal_cents
    }
    session.delete("cart")
    redirect_to order_confirmation_path(reference)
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

  def confirmation_item(item)
    { "name" => item.wine.name, "producer" => item.wine.producer, "quantity" => item.quantity, "line_total_cents" => item.line_total_cents }
  end
end
