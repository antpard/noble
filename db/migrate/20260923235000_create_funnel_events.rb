class CreateFunnelEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :funnel_events do |t|
      t.string :event_name, null: false

      t.timestamps
    end

    add_index :funnel_events, :event_name
  end
end
