class HomeController < ApplicationController
  def index
    @pantry_items = session[:pantry_items] || []
    @recipes = RecipeSearch.new(pantry_items: @pantry_items).call(limit: 50)
  end
end
