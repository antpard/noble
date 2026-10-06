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

    order = OrderCheckout.call!(user: Current.user, attributes: order_attributes, cart_state: @cart_state)
    stripe_session = StripeCheckoutSession.create(order:)

    redirect_to stripe_session.url, allow_other_host: true
  rescue OrderCheckout::Unavailable => error
    @order.errors.add(:base, error.message)
    render :show, status: :unprocessable_entity
  rescue StripeCheckoutSession::Error, Stripe::StripeError
    order&.fail_payment!
    @order.errors.add(:base, "We could not open secure checkout. Your cart is still available; please try again.")
    render :show, status: :unprocessable_entity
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

  def order_params
    params.expect(order: %i[name email phone address city postal_code delivery_method])
  end

  def order_attributes
    order_params.to_h
  end
end
