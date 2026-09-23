class OrdersController < ApplicationController
  def lookup
    return if params[:reference].blank?

    @reference = params[:reference].to_s.strip.upcase
    order = Order.find_by(reference: @reference)
    return redirect_to order_confirmation_path(order.reference) if order

    @lookup_error = "We could not find that order reference."
    render :lookup, status: :unprocessable_entity
  end

  def confirmation
    @order = Order.includes(:items).find_by(reference: params[:id])
    redirect_to order_lookup_path, alert: "We could not find that order." unless @order
  end
end
