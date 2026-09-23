class AddStatusToOrders < ActiveRecord::Migration[8.1]
  def change
    add_column :orders, :status, :string, null: false, default: "received"
    add_check_constraint :orders, "status IN ('received', 'preparing', 'shipped')", name: "orders_status_valid"
  end
end
