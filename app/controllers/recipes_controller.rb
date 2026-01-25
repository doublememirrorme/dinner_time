class RecipesController < ApplicationController
  def index
    pantry_items = session[:pantry_items] || []
    offset = params[:offset].to_i
    excluded_ids = parse_excluded_ids

    @recipes = RecipeSearch
      .new(pantry_items: pantry_items, excluded_ids: excluded_ids)
      .call(limit: 50, offset: offset)

    render partial: "recipes/cards", locals: { recipes: @recipes }
  end

  private

  def parse_excluded_ids
    return [] if params[:excluded_ids].blank?

    params[:excluded_ids]
      .to_s
      .split(",")
      .map(&:to_i)
      .reject(&:zero?)
  end
end
