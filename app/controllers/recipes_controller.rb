class RecipesController < ApplicationController
  def show
    @recipe = Recipe.find(params[:id])
    @ingredients = @recipe.recipe_ingredients.order(:raw_text)
  end
end
