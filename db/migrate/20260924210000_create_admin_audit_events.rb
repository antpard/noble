class CreateAdminAuditEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :admin_audit_events do |t|
      t.references :user, null: false, foreign_key: true
      t.string :action, null: false
      t.string :auditable_type, null: false
      t.bigint :auditable_id, null: false
      t.jsonb :before_data, null: false, default: {}
      t.jsonb :after_data, null: false, default: {}
      t.datetime :created_at, null: false
    end

    add_index :admin_audit_events, %i[auditable_type auditable_id created_at]
    add_index :admin_audit_events, %i[action created_at]
    add_index :admin_audit_events, %i[user_id created_at]
  end
end
