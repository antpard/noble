class AddOccasionToWines < ActiveRecord::Migration[8.1]
  def change
    add_column :wines, :occasion, :string, null: false, default: "For the table"
    change_column_default :wines, :occasion, from: "For the table", to: nil
  end
end
