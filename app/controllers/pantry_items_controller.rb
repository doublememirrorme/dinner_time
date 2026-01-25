class PantryItemsController < ApplicationController
  def create
    session[:pantry_items] ||= []
    input = params.require(:ingredient).to_s

    ingredients = input.split(",").map(&:strip).reject(&:blank?)
    return redirect_to root_path if ingredients.empty?

    session[:pantry_items] |= ingredients
    redirect_to root_path
  end

  def destroy
    session[:pantry_items] ||= []
    ingredient = params[:id].to_s
    session[:pantry_items] -= [ ingredient ]
    redirect_to root_path
  end
end
