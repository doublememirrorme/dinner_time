Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "home#index"
  resources :pantry_items, only: [ :create, :destroy ]
  resources :recipes, only: [ :index ]

  post "admin/import_recipes", to: "admin#import_recipes"
end
