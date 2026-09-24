class AddRolesAndWineVisibility < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :role, :string, null: false, default: "customer"
    add_column :wines, :active, :boolean, null: false, default: true
  end
end
