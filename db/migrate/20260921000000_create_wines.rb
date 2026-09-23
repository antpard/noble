class CreateWines < ActiveRecord::Migration[8.1]
  def change
    create_table :wines do |t|
      t.string :name, null: false
      t.string :producer, null: false
      t.string :slug, null: false
      t.string :wine_type, null: false
      t.string :region, null: false
      t.string :country, null: false
      t.integer :vintage, null: false
      t.integer :price_cents, null: false
      t.integer :stock, null: false, default: 0
      t.text :tasting_notes, null: false
      t.text :pairing, null: false
      t.string :visual_tone, null: false
      t.timestamps
    end

    add_index :wines, :slug, unique: true
    add_index :wines, :wine_type
    add_index :wines, :region
  end
end
