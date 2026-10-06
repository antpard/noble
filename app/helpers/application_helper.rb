module ApplicationHelper
  def canonical_url
    "#{request.base_url}#{request.path}"
  end

  def cart_item_count
    Cart.new({ "cart" => (session["cart"] || {}).dup }).total_quantity
  end
end
