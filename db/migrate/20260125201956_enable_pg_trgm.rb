class EnablePgTrgm < ActiveRecord::Migration[8.1]
  def change
    enable_extension "pg_trgm"
    add_index :recipe_ingredients, :raw_text,
              using: :gin,
              opclass: :gin_trgm_ops,
              name: "index_recipe_ingredients_on_raw_text_trgm"
  end
end
