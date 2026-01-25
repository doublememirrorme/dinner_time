require "test_helper"

class RecipesControllerTest < ActionDispatch::IntegrationTest
  test "should get show" do
    get recipe_url(recipes(:one))
    assert_response :success
  end
end
