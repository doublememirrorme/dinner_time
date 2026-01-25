require "json"

namespace :import do
  desc "Import recipes from json (usage: bin/rails import:recipes[recipes-en.json])"
  task :recipes, [ :path ] => :environment do |_, args|
    path = validate_file_path(args[:path])
    reset_database if should_reset?
    ingredient_cache = load_ingredient_cache
    data = read_and_parse_json(path)
    import_recipes(data, ingredient_cache)
    print_summary
  end

  def validate_file_path(path)
    file_path = path || "recipes-en.json"
    raise "File not found: #{file_path}" unless File.exist?(file_path)
    file_path
  end

  def should_reset?
    ENV["RESET"] == "1"
  end

  def reset_database
    RecipeIngredient.delete_all
    Ingredient.delete_all
    Recipe.delete_all
  end

  def load_ingredient_cache
    Ingredient.pluck(:name, :id).to_h
  end

  def read_and_parse_json(path)
    puts "Reading #{path}..."
    JSON.parse(File.read(path))
  end

  def import_recipes(data, ingredient_cache)
    puts "Importing #{data.size} recipes..."
    ActiveRecord::Base.transaction do
      data.each_with_index do |row, idx|
        import_single_recipe(row, ingredient_cache)
        log_progress(idx + 1, data.size)
      end
    end
  end

  def import_single_recipe(row, ingredient_cache)
    recipe = create_recipe(row)
    normalized = normalize_ingredients(row["ingredients"])
    ensure_ingredients_exist(normalized, ingredient_cache)
    create_recipe_ingredients(recipe, normalized, ingredient_cache)
  end

  def create_recipe(row)
    Recipe.create!(
      title: row["title"],
      cook_time: row["cook_time"],
      prep_time: row["prep_time"],
      ratings: row["ratings"],
      cuisine: row["cuisine"],
      category: row["category"],
      author: row["author"],
      image: row["image"]
    )
  end

  def normalize_ingredients(raw_ingredients)
    Array(raw_ingredients)
      .map { |text| [ text, IngredientNormalizer.call(text) ] }
      .reject { |_, normalized| normalized.blank? }
      .uniq { |_, normalized| normalized }
  end

  def ensure_ingredients_exist(normalized, ingredient_cache)
    missing_names = find_missing_ingredients(normalized, ingredient_cache)
    return if missing_names.empty?

    create_missing_ingredients(missing_names)
    update_cache_with_new_ingredients(missing_names, ingredient_cache)
  end

  def find_missing_ingredients(normalized, ingredient_cache)
    normalized
      .map(&:last)
      .uniq
      .reject { |name| ingredient_cache.key?(name) }
  end

  def create_missing_ingredients(missing_names)
    Ingredient.insert_all(
      missing_names.map { |name| ingredient_attributes(name) },
      unique_by: :index_ingredients_on_name
    )
  end

  def ingredient_attributes(name)
    {
      name: name,
      created_at: Time.current,
      updated_at: Time.current
    }
  end

  def update_cache_with_new_ingredients(missing_names, ingredient_cache)
    Ingredient
      .where(name: missing_names)
      .pluck(:name, :id)
      .each { |name, id| ingredient_cache[name] = id }
  end

  def create_recipe_ingredients(recipe, normalized, ingredient_cache)
    joins = build_recipe_ingredient_joins(recipe, normalized, ingredient_cache)
    RecipeIngredient.insert_all(
      joins,
      unique_by: :index_recipe_ingredients_on_recipe_id_and_ingredient_id
    )
  end

  def build_recipe_ingredient_joins(recipe, normalized, ingredient_cache)
    normalized.map do |raw_text, name|
      {
        recipe_id: recipe.id,
        ingredient_id: ingredient_cache.fetch(name),
        raw_text: raw_text,
        created_at: Time.current,
        updated_at: Time.current
      }
    end
  end

  def log_progress(current, total)
    puts "Imported #{current}/#{total}" if (current % 500).zero?
  end

  def print_summary
    puts "Done."
    puts "Recipes: #{Recipe.count}, Ingredients: #{Ingredient.count}, Joins: #{RecipeIngredient.count}"
  end
end
