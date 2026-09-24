class CheckoutController < ApplicationController
  before_action :load_cart

  def show
    return redirect_to(@cart_state.present? ? cart_path : wines_path) unless checkout_ready?

    FunnelEvent.track("checkout_viewed")
    @order = Order.new(
      name: Current.user.name,
      email: Current.user.email_address,
      phone: Current.user.phone
    )
  end

  def create
    return redirect_to cart_path unless cart_has_lines?

    @order = Order.new(order_params)
    unless @order.valid?
      return render :show, status: :unprocessable_entity
    end

    checkout_lines = requested_items
    return redirect_to cart_path if checkout_lines.empty?

    order = Order.transaction do
      locked_lines = checkout_lines.map { |wine, quantity| [ Wine.lock.find(wine.id), quantity ] }
      if locked_lines.any? { |wine, quantity| wine.stock < quantity }
        @order.errors.add(:base, "One or more bottles are no longer available in the requested quantity.")
        raise ActiveRecord::Rollback
      end

      subtotal_cents = locked_lines.sum { |wine, quantity| wine.price_cents * quantity }
      customer_details = {
        name: order_attributes["name"],
        email_address: order_attributes["email"],
        phone: order_attributes["phone"]
      }
      unless Current.user.update(customer_details)
        @order.errors.add(:base, "Please check your contact details before placing the order.")
        raise ActiveRecord::Rollback
      end

      persisted_order = Order.create!(
        reference: "NBL-#{SecureRandom.hex(3).upcase}",
        **order_attributes.to_h.symbolize_keys,
        subtotal_cents: subtotal_cents,
        user: Current.user
      )
      locked_lines.each do |wine, quantity|
        persisted_order.items.create!(
          wine: wine,
          name: wine.name,
          producer: wine.producer,
          quantity: quantity,
          unit_price_cents: wine.price_cents,
          line_total_cents: wine.price_cents * quantity
        )
        wine.update!(stock: wine.stock - quantity)
      end
      persisted_order
    end
    return render :show, status: :unprocessable_entity unless order

    FunnelEvent.track("order_completed")
    session.delete("cart")
    redirect_to order_confirmation_path(order.reference)
  end

  private

  def load_cart
    @cart_state = (session["cart"] || {}).dup
    state = { "cart" => @cart_state.dup }
    @cart = Cart.new(state)
  end

  def cart_has_lines?
    @cart_state.present?
  end

  def checkout_ready?
    @cart_state.present? && @cart.items.length == @cart_state.length && @cart.unavailable_items.empty?
  end

  def requested_items
    @cart_state.filter_map do |wine_id, quantity|
      wine = Wine.find_by(id: wine_id)
      parsed_quantity = Integer(quantity, exception: false).to_i
      next unless wine && parsed_quantity.positive?

      [ wine, parsed_quantity ]
    end
  end

  def order_params
    params.expect(order: %i[name email phone address city postal_code delivery_method])
  end

  def order_attributes
    order_params.to_h
  end
end
