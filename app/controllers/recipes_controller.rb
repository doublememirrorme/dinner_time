class RecipesController < ApplicationController
  def index
    pantry_items = session[:pantry_items] || []
    offset = params[:offset].to_i
    @recipes = RecipeSearch
      .new(pantry_items: pantry_items)
      .call(limit: 50, offset: offset)

    render partial: "recipes/cards", locals: { recipes: @recipes }
  end
end
