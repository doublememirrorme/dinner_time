class AddFullTextSearchToRecipeIngredients < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    add_column :recipe_ingredients, :parsed_name, :string

    execute <<~SQL
      ALTER TABLE recipe_ingredients
      ADD COLUMN searchable tsvector
      GENERATED ALWAYS AS (
        to_tsvector('english', coalesce(parsed_name, raw_text, ''))
      ) STORED
    SQL

    add_index :recipe_ingredients, :searchable, using: :gin, algorithm: :concurrently
    add_index :recipe_ingredients, :parsed_name, using: :gin, opclass: :gin_trgm_ops, algorithm: :concurrently
  end

  def down
    remove_index :recipe_ingredients, :parsed_name, algorithm: :concurrently
    remove_index :recipe_ingredients, :searchable, algorithm: :concurrently
    remove_column :recipe_ingredients, :searchable
    remove_column :recipe_ingredients, :parsed_name
  end
end
