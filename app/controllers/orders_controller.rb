class OrdersController < ApplicationController
  allow_unauthenticated_access
  before_action :require_authentication, only: :payment_attempt

  def lookup
    return if params[:reference].blank?

    @reference = params[:reference].to_s.strip.upcase
    unless @reference.match?(/\ANBL-[A-Z0-9]+\z/)
      @lookup_error = "Enter a reference like NBL-ABC123."
      return render :lookup, status: :unprocessable_entity
    end

    order = Order.find_by(reference: @reference)
    return redirect_to order_confirmation_path(order.reference) if order

    @lookup_error = "We could not find that order reference."
    render :lookup, status: :unprocessable_entity
  end

  def confirmation
    @order = Order.includes(:items).find_by(reference: params[:id])
    redirect_to order_lookup_path, alert: "We could not find that order." unless @order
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
end
