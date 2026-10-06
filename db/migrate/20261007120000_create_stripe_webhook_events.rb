class CreateStripeWebhookEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :stripe_webhook_events do |t|
      t.string :stripe_event_id, null: false
      t.string :event_type, null: false
      t.string :stripe_resource_id
      t.references :order, foreign_key: true
      t.string :processing_status, null: false, default: "pending"
      t.datetime :processed_at
      t.timestamps
    end

    add_index :stripe_webhook_events, :stripe_event_id, unique: true
    add_index :stripe_webhook_events, :stripe_resource_id
    add_check_constraint :stripe_webhook_events,
                         "processing_status IN ('pending', 'processed', 'ignored')",
                         name: "stripe_webhook_events_processing_status_valid"
  end
end
