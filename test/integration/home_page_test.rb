require "test_helper"

class HomePageTest < ActionDispatch::IntegrationTest
  test "home page responds successfully with the first flow" do
    get root_path

    assert_response :success
    assert_select "h1", "Orçamento Familiar"
    assert_select "p", /entradas previstas do caixa real confirmado/
    assert_select "nav", /Abrir um mês/
  end
end
