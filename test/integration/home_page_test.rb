require "test_helper"

class HomePageTest < ActionDispatch::IntegrationTest
  test "home page responds successfully with bootstrap message" do
    get root_path

    assert_response :success
    assert_select "h1", "Orçamento Familiar"
    assert_select "p", /bootstrap do Orçamento Familiar está pronto/
    assert_select "p", /fluxos de orçamento ainda serão implementados/
  end
end
