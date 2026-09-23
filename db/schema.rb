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

ActiveRecord::Schema[8.1].define(version: 2026_09_21_000000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "wines", force: :cascade do |t|
    t.string "country", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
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
  end
end
