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

ActiveRecord::Schema[8.1].define(version: 2026_01_25_204319) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "citext"
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_trgm"

  create_table "recipe_ingredients", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "parsed_name"
    t.string "raw_text"
    t.bigint "recipe_id", null: false
    t.virtual "searchable", type: :tsvector, as: "to_tsvector('english'::regconfig, (COALESCE(parsed_name, raw_text, ''::character varying))::text)", stored: true
    t.datetime "updated_at", null: false
    t.index ["parsed_name"], name: "index_recipe_ingredients_on_parsed_name", opclass: :gin_trgm_ops, using: :gin
    t.index ["raw_text"], name: "index_recipe_ingredients_on_raw_text_trgm", opclass: :gin_trgm_ops, using: :gin
    t.index ["recipe_id", "raw_text"], name: "index_recipe_ingredients_on_recipe_id_and_raw_text", unique: true
    t.index ["recipe_id"], name: "index_recipe_ingredients_on_recipe_id"
    t.index ["searchable"], name: "index_recipe_ingredients_on_searchable", using: :gin
  end

  create_table "recipes", force: :cascade do |t|
    t.string "author"
    t.string "category"
    t.integer "cook_time"
    t.datetime "created_at", null: false
    t.string "cuisine"
    t.string "image"
    t.integer "prep_time"
    t.decimal "ratings"
    t.string "title"
    t.datetime "updated_at", null: false
  end

  add_foreign_key "recipe_ingredients", "recipes"
end
