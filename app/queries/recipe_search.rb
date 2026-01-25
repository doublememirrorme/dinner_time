class RecipeSearch
  def initialize(pantry_items:)
    @pantry_items = Array(pantry_items).map(&:to_s).reject(&:blank?).uniq
  end

  def call(limit: 50, offset: 0)
    return Recipe.none if @pantry_items.empty?

    Recipe
      .joins(:recipe_ingredients)
      .select("recipes.*",
              "COUNT(*) FILTER (WHERE #{match_condition}) AS matched_count",
              "COUNT(*) AS total_ingredients",
              "COUNT(*) - COUNT(*) FILTER (WHERE #{match_condition}) AS missing_count",
              "(COUNT(*) FILTER (WHERE #{match_condition}) = COUNT(*)) AS can_make")
      .group("recipes.id")
      .having("COUNT(*) FILTER (WHERE #{match_condition}) > 0")
      .order(Arel.sql(<<~SQL.squish))
        can_make DESC,
        missing_count ASC,
        matched_count DESC,
        ratings DESC NULLS LAST
      SQL
      .offset(offset)
      .limit(limit)
  end

  private

  def match_condition
    @match_condition ||= @pantry_items
      .map {
        |item|
        sanitize(
          "recipe_ingredients.searchable @@ plainto_tsquery('english', ?)",
          item
        )
      }
      .join(" OR ")
  end

  def sanitize(*args) = ActiveRecord::Base.sanitize_sql_array(args)
end
