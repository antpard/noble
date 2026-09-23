class OrdersController < ApplicationController
  def confirmation
    confirmation = session["order_confirmation"]
    return redirect_to wines_path unless confirmation && confirmation["reference"] == params[:id]

    @confirmation = confirmation
  end
end
