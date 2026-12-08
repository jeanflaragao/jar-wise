require "test_helper"

class HomePageTest < ActionDispatch::IntegrationTest
  test "home page responds successfully with the first flow" do
    get root_path

    assert_response :success
    assert_select "h1", "Orçamento Familiar"
    assert_select "p", /abrir um mês, distribuir a renda/
    assert_select "nav", /Abrir um mês/
  end
end
