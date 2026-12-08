require "test_helper"

class BudgetFlowTest < ActionDispatch::IntegrationTest
  setup do
    Household.find_by(slug: Household::DEFAULT_SLUG)&.destroy!
    @household = Household.create!(name: "Casa demonstração", slug: Household::DEFAULT_SLUG)
    Pot.seed_defaults!
    @necessidades = Pot.find_by!(slug: "necessidades")
    @category = @household.categories.create!(name: "Colégio", pot: @necessidades)
  end

  test "abre competência uma vez, gera recorrência e exibe margem de Necessidades" do
    post budget_months_path, params: { competence: "2026-01", income: "2000,00" }
    month = @household.budget_months.find_by!(competence: Date.new(2026, 1, 1))
    assert_redirected_to budget_month_path(month)
    assert_equal 2_000_00, month.reload.pot_allocations.sum(:allocated_cents)

    post recurrences_path, params: {
      category_id: @category.id,
      amount: "1200,00",
      due_day: 1,
      starts_on: "2026-01-01",
      budget_month_id: month.id
    }
    assert_redirected_to budget_month_path(month)
    post generate_obligations_budget_month_path(month)
    assert_equal 1, month.reload.obligations.count

    get budget_month_path(month, pot: "necessidades")
    assert_response :success
    assert_includes response.body, "Necessidades"
    assert_includes response.body, "Colégio"
    assert_includes response.body, "Margem"
    assert_includes response.body, "R$1.100,00"
    assert_includes response.body, "R$1.200,00"
    assert_includes response.body, "-R$100,00"
  end

  test "reabrir a competência preserva a renda e as alocações existentes" do
    post budget_months_path, params: { competence: "2026-01", income: "2000,00" }
    month = @household.budget_months.find_by!(competence: Date.new(2026, 1, 1))
    original_allocation = month.pot_allocations.find_by!(pot: @necessidades).allocated_cents

    post budget_months_path, params: { competence: "2026-01", income: "9999,99" }

    assert_equal 1, @household.budget_months.count
    assert_equal 6, @household.budget_months.first.pot_allocations.count
    assert_equal 200_000, month.reload.income_cents
    assert_equal original_allocation, month.pot_allocations.find_by!(pot: @necessidades).allocated_cents
  end

  test "não persiste recorrência quando a competência informada não existe" do
    assert_no_difference "Recurrence.count" do
      post recurrences_path, params: {
        category_id: @category.id,
        amount: "1200,00",
        due_day: 1,
        starts_on: "2026-01-01",
        budget_month_id: -1
      }
    end

    assert_response :unprocessable_entity
  end
end
