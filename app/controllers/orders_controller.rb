class OrdersController < ApplicationController
  def confirmation
    @order = Order.includes(:items).find_by(reference: params[:id])
    redirect_to wines_path unless @order
  end
end
