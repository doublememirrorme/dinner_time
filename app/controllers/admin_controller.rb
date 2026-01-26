# frozen_string_literal: true

class AdminController < ApplicationController
  skip_before_action :verify_authenticity_token
  before_action :authenticate_admin

  def import_recipes
    if Recipe.any?
      render plain: "Already have #{Recipe.count} recipes. Set RESET=1 env var to reimport.", status: :ok
      return
    end

    importer = RecipeImporter.new("recipes-en.json")
    importer.call

    render plain: "Import complete! Recipes: #{Recipe.count}", status: :ok
  rescue => e
    render plain: "Import failed: #{e.message}", status: :internal_server_error
  end

  private

  def authenticate_admin
    provided_token = request.headers["X-Admin-Token"] || params[:token]
    expected_token = ENV["ADMIN_TOKEN"]

    return if expected_token.present? && ActiveSupport::SecurityUtils.secure_compare(provided_token.to_s, expected_token)

    render plain: "Unauthorized", status: :unauthorized
  end
end
