class DropIngredientsTable < ActiveRecord::Migration[8.1]
  def change
    remove_foreign_key :recipe_ingredients, :ingredients
    remove_index :recipe_ingredients, :ingredient_id
    remove_index :recipe_ingredients, [ :recipe_id, :ingredient_id ]
    remove_column :recipe_ingredients, :ingredient_id, :bigint

    add_index :recipe_ingredients, [ :recipe_id, :raw_text ], unique: true

    drop_table :ingredients do |t|
      t.citext :name, null: false
      t.timestamps
      t.index :name, unique: true
    end
  end
end
