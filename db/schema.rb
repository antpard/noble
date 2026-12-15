# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_16_090000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "admin_audit_events", force: :cascade do |t|
    t.string "action", null: false
    t.jsonb "after_data", default: {}, null: false
    t.bigint "auditable_id", null: false
    t.string "auditable_type", null: false
    t.jsonb "before_data", default: {}, null: false
    t.datetime "created_at", null: false
    t.bigint "user_id", null: false
    t.index ["action", "created_at"], name: "index_admin_audit_events_on_action_and_created_at"
    t.index ["auditable_type", "auditable_id", "created_at"], name: "idx_on_auditable_type_auditable_id_created_at_ce128dc41d"
    t.index ["user_id", "created_at"], name: "index_admin_audit_events_on_user_id_and_created_at"
    t.index ["user_id"], name: "index_admin_audit_events_on_user_id"
  end

  create_table "funnel_events", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "event_name", null: false
    t.datetime "updated_at", null: false
    t.index ["event_name"], name: "index_funnel_events_on_event_name"
  end

  create_table "journal_articles", force: :cascade do |t|
    t.string "title", null: false
    t.string "slug", null: false
    t.string "category", null: false
    t.string "excerpt", null: false
    t.text "body", null: false
    t.datetime "published_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["published_at"], name: "index_journal_articles_on_published_at"
    t.index ["slug"], name: "index_journal_articles_on_slug", unique: true
  end

  create_table "order_items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "line_total_cents", null: false
    t.string "name", null: false
    t.bigint "order_id", null: false
    t.string "producer", null: false
    t.integer "quantity", null: false
    t.integer "unit_price_cents", null: false
    t.datetime "updated_at", null: false
    t.bigint "wine_id", null: false
    t.index ["order_id"], name: "index_order_items_on_order_id"
    t.index ["wine_id"], name: "index_order_items_on_wine_id"
    t.check_constraint "line_total_cents >= 0", name: "order_items_line_total_cents_non_negative"
    t.check_constraint "quantity > 0", name: "order_items_quantity_positive"
    t.check_constraint "unit_price_cents >= 0", name: "order_items_unit_price_cents_non_negative"
  end

  create_table "orders", force: :cascade do |t|
    t.string "address", null: false
    t.string "city", null: false
    t.datetime "created_at", null: false
    t.string "delivery_method", null: false
    t.string "email", null: false
    t.string "name", null: false
    t.datetime "paid_at"
    t.string "payment_status", default: "paid", null: false
    t.string "phone", null: false
    t.string "postal_code", null: false
    t.string "reference", null: false
    t.datetime "reservation_expires_at"
    t.integer "shipping_cents", default: 0, null: false
    t.string "status", default: "received", null: false
    t.datetime "stock_released_at"
    t.string "stripe_checkout_session_id"
    t.string "stripe_payment_intent_id"
    t.integer "subtotal_cents", null: false
    t.integer "total_cents", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["reference"], name: "index_orders_on_reference", unique: true
    t.index ["stripe_checkout_session_id"], name: "index_orders_on_stripe_checkout_session_id", unique: true
    t.index ["stripe_payment_intent_id"], name: "index_orders_on_stripe_payment_intent_id"
    t.index ["user_id"], name: "index_orders_on_user_id"
    t.check_constraint "payment_status::text = ANY (ARRAY['pending'::character varying::text, 'paid'::character varying::text, 'failed'::character varying::text, 'expired'::character varying::text, 'refunded'::character varying::text])", name: "orders_payment_status_valid"
    t.check_constraint "shipping_cents >= 0 AND total_cents >= 0 AND total_cents = (subtotal_cents + shipping_cents)", name: "orders_totals_non_negative"
    t.check_constraint "status::text = ANY (ARRAY['awaiting_payment'::character varying::text, 'received'::character varying::text, 'preparing'::character varying::text, 'shipped'::character varying::text, 'cancelled'::character varying::text])", name: "orders_status_valid"
    t.check_constraint "subtotal_cents >= 0", name: "orders_subtotal_cents_non_negative"
  end

  create_table "sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "ip_address"
    t.datetime "last_seen_at"
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "stripe_webhook_events", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "event_type", null: false
    t.bigint "order_id"
    t.datetime "processed_at"
    t.string "processing_status", default: "pending", null: false
    t.string "stripe_event_id", null: false
    t.string "stripe_resource_id"
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_stripe_webhook_events_on_order_id"
    t.index ["stripe_event_id"], name: "index_stripe_webhook_events_on_stripe_event_id", unique: true
    t.index ["stripe_resource_id"], name: "index_stripe_webhook_events_on_stripe_resource_id"
    t.check_constraint "processing_status::text = ANY (ARRAY['pending'::character varying::text, 'processed'::character varying::text, 'ignored'::character varying::text])", name: "stripe_webhook_events_processing_status_valid"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email_address", null: false
    t.string "name", default: "", null: false
    t.string "password_digest", null: false
    t.string "phone"
    t.string "role", default: "customer", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "wines", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "country", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "occasion", null: false
    t.text "pairing", null: false
    t.integer "price_cents", null: false
    t.string "producer", null: false
    t.string "region", null: false
    t.string "slug", null: false
    t.integer "stock", default: 0, null: false
    t.text "tasting_notes", null: false
    t.datetime "updated_at", null: false
    t.integer "vintage", null: false
    t.string "visual_tone", null: false
    t.string "wine_type", null: false
    t.index ["region"], name: "index_wines_on_region"
    t.index ["slug"], name: "index_wines_on_slug", unique: true
    t.index ["wine_type"], name: "index_wines_on_wine_type"
    t.check_constraint "price_cents > 0", name: "wines_price_cents_positive"
    t.check_constraint "stock >= 0", name: "wines_stock_non_negative"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "admin_audit_events", "users"
  add_foreign_key "order_items", "orders"
  add_foreign_key "order_items", "wines"
  add_foreign_key "orders", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "stripe_webhook_events", "orders"
end
