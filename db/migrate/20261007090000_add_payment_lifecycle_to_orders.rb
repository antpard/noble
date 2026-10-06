class AddPaymentLifecycleToOrders < ActiveRecord::Migration[8.1]
  def up
    add_column :orders, :payment_status, :string, default: "paid", null: false
    add_column :orders, :shipping_cents, :integer, default: 0, null: false
    add_column :orders, :total_cents, :integer
    add_column :orders, :stripe_checkout_session_id, :string
    add_column :orders, :stripe_payment_intent_id, :string
    add_column :orders, :paid_at, :datetime
    add_column :orders, :reservation_expires_at, :datetime
    add_column :orders, :stock_released_at, :datetime

    execute "UPDATE orders SET total_cents = subtotal_cents"
    change_column_null :orders, :total_cents, false
    add_index :orders, :stripe_checkout_session_id, unique: true
    add_index :orders, :stripe_payment_intent_id
    add_check_constraint :orders, "payment_status IN ('pending', 'paid', 'failed', 'expired', 'refunded')", name: "orders_payment_status_valid"
    add_check_constraint :orders, "shipping_cents >= 0 AND total_cents >= 0 AND total_cents = subtotal_cents + shipping_cents", name: "orders_totals_non_negative"

    remove_check_constraint :orders, name: "orders_status_valid"
    add_check_constraint :orders, "status IN ('awaiting_payment', 'received', 'preparing', 'shipped', 'cancelled')", name: "orders_status_valid"
  end

  def down
    remove_check_constraint :orders, name: "orders_status_valid"
    add_check_constraint :orders, "status IN ('received', 'preparing', 'shipped')", name: "orders_status_valid"
    remove_check_constraint :orders, name: "orders_totals_non_negative"
    remove_check_constraint :orders, name: "orders_payment_status_valid"
    remove_index :orders, :stripe_payment_intent_id
    remove_index :orders, :stripe_checkout_session_id
    remove_column :orders, :stock_released_at
    remove_column :orders, :reservation_expires_at
    remove_column :orders, :paid_at
    remove_column :orders, :stripe_payment_intent_id
    remove_column :orders, :stripe_checkout_session_id
    remove_column :orders, :total_cents
    remove_column :orders, :shipping_cents
    remove_column :orders, :payment_status
  end
end
