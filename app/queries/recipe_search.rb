class RecipeSearch
  def initialize(pantry_items:, excluded_ids: [])
    @pantry_items = Array(pantry_items).map(&:to_s).reject(&:blank?).uniq
    @excluded_ids = Array(excluded_ids).map(&:to_i).reject(&:zero?)
  end

  def call(limit: 50, offset: 0)
    return Recipe.none if @pantry_items.empty?

    base_query
      .then { |q| exclude_recipes(q) }
      .offset(offset)
      .limit(limit)
  end

  private

  def base_query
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
  end

  def exclude_recipes(query)
    return query if @excluded_ids.empty?

    query.where.not(id: @excluded_ids)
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
