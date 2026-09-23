class AddOrderAndInventoryIntegrityConstraints < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :wines, "price_cents > 0", name: "wines_price_cents_positive"
    add_check_constraint :wines, "stock >= 0", name: "wines_stock_non_negative"
    add_check_constraint :orders, "subtotal_cents >= 0", name: "orders_subtotal_cents_non_negative"
    add_check_constraint :order_items, "quantity > 0", name: "order_items_quantity_positive"
    add_check_constraint :order_items, "unit_price_cents >= 0", name: "order_items_unit_price_cents_non_negative"
    add_check_constraint :order_items, "line_total_cents >= 0", name: "order_items_line_total_cents_non_negative"
  end
end
