class CreateOrdersAndOrderItems < ActiveRecord::Migration[8.1]
  def change
    create_table :orders do |t|
      t.string :reference, null: false
      t.string :name, null: false
      t.string :email, null: false
      t.string :phone, null: false
      t.string :address, null: false
      t.string :city, null: false
      t.string :postal_code, null: false
      t.string :delivery_method, null: false
      t.integer :subtotal_cents, null: false
      t.timestamps
    end
    add_index :orders, :reference, unique: true

    create_table :order_items do |t|
      t.references :order, null: false, foreign_key: true
      t.references :wine, null: false, foreign_key: true
      t.string :name, null: false
      t.string :producer, null: false
      t.integer :quantity, null: false
      t.integer :unit_price_cents, null: false
      t.integer :line_total_cents, null: false
      t.timestamps
    end
  end
end
