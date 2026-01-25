require "json"
require "ingreedy"

namespace :import do
  desc "Import recipes from json (usage: bin/rails import:recipes[recipes-en.json])"
  task :recipes, [ :path ] => :environment do |_, args|
    importer = RecipeImporter.new(args[:path])
    importer.call
  end
end

class RecipeImporter
  PROGRESS_INTERVAL = 500

  def initialize(path)
    @path = path || "recipes-en.json"
    @parse_failures = 0
  end

  def call
    validate_file!
    reset_if_requested
    import_all_recipes
    report_results
  end

  private

  attr_reader :path
  attr_accessor :parse_failures

  def validate_file!
    raise "File not found: #{path}" unless File.exist?(path)
  end

  def reset_if_requested
    return unless ENV["RESET"] == "1"

    RecipeIngredient.delete_all
    Recipe.delete_all
  end

  def import_all_recipes
    puts "Importing #{recipes_data.size} recipes..."

    ActiveRecord::Base.transaction do
      recipes_data.each_with_index do |row, idx|
        import_recipe(row)
        report_progress(idx)
      end
    end
  end

  def recipes_data
    @recipes_data ||= JSON.parse(File.read(path))
  end

  def import_recipe(row)
    recipe = create_recipe(row)
    create_ingredients(recipe, row["ingredients"])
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

  def create_ingredients(recipe, raw_ingredients)
    ingredients = normalize_ingredients(raw_ingredients)
    return if ingredients.empty?

    records = ingredients.map { |text| build_ingredient_record(recipe, text) }
    RecipeIngredient.insert_all(records)
  end

  def normalize_ingredients(raw_ingredients)
    Array(raw_ingredients)
      .map(&:to_s)
      .map(&:strip)
      .reject(&:blank?)
      .uniq
  end

  def build_ingredient_record(recipe, text)
    parsed = parse_ingredient(text)
    self.parse_failures += 1 if parsed.nil?

    { recipe_id: recipe.id, raw_text: text, parsed_name: parsed }
  end

  def parse_ingredient(text)
    result = Ingreedy.parse(text)
    result.ingredient&.strip&.downcase.presence
  rescue Ingreedy::ParseFailed
    nil
  end

  def report_progress(idx)
    count = idx + 1
    return unless (count % PROGRESS_INTERVAL).zero?

    puts "Imported #{count}/#{recipes_data.size}"
  end

  def report_results
    puts "Done. Recipes: #{Recipe.count}, Ingredients: #{RecipeIngredient.count}"
    puts "Parse failures: #{parse_failures} (will fall back to raw_text for search)"
  end
end
