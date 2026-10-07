class OrdersController < ApplicationController
  def lookup
    return if params[:reference].blank?

    @reference = params[:reference].to_s.strip.upcase
    unless @reference.match?(/\ANBL-[A-Z0-9]+\z/)
      @lookup_error = "Enter a reference like NBL-ABC123."
      return render :lookup, status: :unprocessable_entity
    end

    order = Current.user.orders.find_by(reference: @reference)
    return redirect_to order_confirmation_path(order.reference) if order

    @lookup_error = "We could not find that order reference."
    render :lookup, status: :unprocessable_entity
  end

  def confirmation
    @order = Current.user.orders.includes(:items).find_by(reference: params[:id])
    return head :not_found unless @order

    session.delete(:cart) if @order.payment_status == "paid" && cart_matches_order?
  end

  def payment_attempt
    @order = Current.user.orders.includes(:items).find(params[:id])
    OrderCheckout.retry!(order: @order)
    stripe_session = StripeCheckoutSession.create(order: @order)

    redirect_to stripe_session.url, allow_other_host: true
  rescue OrderCheckout::Unavailable => error
    redirect_to order_confirmation_path(@order.reference), alert: error.message
  rescue StripeCheckoutSession::Error, Stripe::StripeError
    @order.fail_payment!
    redirect_to order_confirmation_path(@order.reference), alert: "We could not open secure checkout. Please try again."
  end

  private

  def cart_matches_order?
    cart = session["cart"] || {}
    expected = @order.items.index_with(&:quantity).transform_keys { |item| item.wine_id.to_s }
    cart.stringify_keys == expected
  end
end
