class Recipe < ApplicationRecord
  has_many :recipe_ingredients, dependent: :delete_all
end
