# frozen_string_literal: true

namespace :import do
  desc "Import recipes from json (usage: bin/rails import:recipes[recipes-en.json])"
  task :recipes, [ :path ] => :environment do |_, args|
    importer = RecipeImporter.new(args[:path])
    importer.call
  end
end
