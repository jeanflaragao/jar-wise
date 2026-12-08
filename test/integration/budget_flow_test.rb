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

  test "separa entrada prevista da data efetiva e confirma sem duplicar" do
    post budget_months_path, params: { competence: "2026-01", income: "2000,00", opening_balance: "100,00" }
    month = @household.budget_months.find_by!(competence: Date.new(2026, 1, 1))

    post budget_month_cash_movements_path(month), params: {
      amount: "500,00",
      effective_on: "2025-12-31",
      description: "Salário fictício",
      idempotency_key: "salary-2025-12-31"
    }
    movement = month.cash_movements.find_by!(idempotency_key: "salary-2025-12-31")

    assert_equal Date.new(2026, 1, 1), movement.budget_month.competence
    assert_equal Date.new(2025, 12, 31), movement.effective_on
    assert_equal 10_000, month.reload.confirmed_balance_cents

    post confirm_cash_movement_budget_month_path(month), params: {
      movement_id: movement.id,
      amount: "550,00",
      effective_on: "2025-12-31"
    }
    post confirm_cash_movement_budget_month_path(month), params: {
      movement_id: movement.id,
      amount: "999,00",
      effective_on: "2026-01-20"
    }

    assert_equal 1, month.cash_movements.count
    assert_equal 65_000, month.reload.confirmed_balance_cents
    assert_equal 55_000, movement.reload.amount_cents
  end

  test "pagamento liquida obrigação e reenvio idempotente não cria outra saída" do
    post budget_months_path, params: { competence: "2026-01", income: "2000,00", opening_balance: "100,00" }
    month = @household.budget_months.find_by!(competence: Date.new(2026, 1, 1))
    post recurrences_path, params: {
      category_id: @category.id,
      amount: "1200,00",
      due_day: 1,
      starts_on: "2026-01-01",
      budget_month_id: month.id
    }
    obligation = month.obligations.first

    assert_difference "CashMovement.count", 1 do
      post payments_budget_month_path(month), params: {
        obligation_id: obligation.id,
        amount: "1150,00",
        effective_on: "2026-01-03",
        idempotency_key: "payment-#{obligation.id}"
      }
    end
    assert_difference "CashMovement.count", 0 do
      post payments_budget_month_path(month), params: {
        obligation_id: obligation.id,
        amount: "999,00",
        effective_on: "2026-01-04",
        idempotency_key: "payment-#{obligation.id}"
      }
    end

    assert_equal "realized", obligation.reload.status
    payment = month.cash_movements.find_by!(obligation: obligation)
    assert_equal "outflow", payment.direction
    assert_equal 115_000, payment.amount_cents
    assert_equal 120_000, payment.nominal_amount_cents
    assert_equal(-5_000, payment.adjustment_cents)
    assert_equal Date.new(2026, 1, 3), payment.effective_on
    assert_equal(-105_000, month.reload.confirmed_balance_cents)

    get budget_month_path(month)
    assert_includes response.body, "ajuste: -R$50,00"
  end

  test "colisão de chave de entrada em outro mês retorna erro controlado" do
    post budget_months_path, params: { competence: "2026-01", income: "2000,00", opening_balance: "100,00" }
    first_month = @household.budget_months.find_by!(competence: Date.new(2026, 1, 1))
    post budget_month_cash_movements_path(first_month), params: {
      amount: "500,00",
      effective_on: "2026-01-10",
      description: "Entrada fictícia",
      idempotency_key: "shared-key"
    }

    post budget_months_path, params: { competence: "2026-02", income: "2000,00", opening_balance: "100,00" }
    second_month = @household.budget_months.find_by!(competence: Date.new(2026, 2, 1))
    post budget_month_cash_movements_path(second_month), params: {
      amount: "700,00",
      effective_on: "2026-02-10",
      description: "Outra entrada fictícia",
      idempotency_key: "shared-key"
    }

    assert_redirected_to budget_month_path(second_month)
    follow_redirect!
    assert_includes response.body, "outro mês ou fluxo"
    assert_equal 1, CashMovement.where(idempotency_key: "shared-key").count
  end

  test "pagamento rejeita obrigação de outra família" do
    other_household = Household.create!(name: "Outra casa", slug: "outra-casa-#{SecureRandom.hex(3)}")
    other_category = other_household.categories.create!(name: "Conta externa", pot: @necessidades)
    other_month = other_household.budget_months.create!(competence: Date.new(2026, 1, 1), income_cents: 200_000, opening_balance_cents: 10_000)
    recurrence = other_category.recurrences.create!(amount_cents: 10_000, due_day: 5, starts_on: Date.new(2026, 1, 1))
    obligation = recurrence.generate_for!(other_month)

    assert_raises(ArgumentError) do
      CashMovement.confirm_payment!(
        budget_month: @household.budget_months.create!(competence: Date.new(2026, 1, 1), income_cents: 200_000, opening_balance_cents: 10_000),
        obligation: obligation,
        amount_cents: 10_000,
        effective_on: Date.new(2026, 1, 5),
        idempotency_key: "cross-household-payment"
      )
    end
    assert_empty other_month.cash_movements
    assert_equal "open", obligation.reload.status
  end

  test "pagamento não reutiliza chave de uma entrada" do
    post budget_months_path, params: { competence: "2026-01", income: "2000,00", opening_balance: "100,00" }
    month = @household.budget_months.find_by!(competence: Date.new(2026, 1, 1))
    post budget_month_cash_movements_path(month), params: {
      amount: "500,00",
      effective_on: "2026-01-10",
      description: "Entrada fictícia",
      idempotency_key: "reused-key"
    }
    post recurrences_path, params: {
      category_id: @category.id,
      amount: "900,00",
      due_day: 10,
      starts_on: "2026-01-01",
      budget_month_id: month.id
    }
    obligation = month.obligations.first

    assert_no_difference "CashMovement.where(direction: 'outflow').count" do
      post payments_budget_month_path(month), params: {
        obligation_id: obligation.id,
        amount: "900,00",
        effective_on: "2026-01-10",
        idempotency_key: "reused-key"
      }
    end

    assert_redirected_to budget_month_path(month)
    follow_redirect!
    assert_includes response.body, "outro movimento"
    assert_equal "open", obligation.reload.status
  end

  test "projeta o menor saldo e alerta coincidência entre entrada e saída" do
    post budget_months_path, params: { competence: "2026-01", income: "2000,00", opening_balance: "100,00" }
    month = @household.budget_months.find_by!(competence: Date.new(2026, 1, 1))
    post budget_month_cash_movements_path(month), params: {
      amount: "1000,00",
      effective_on: "2026-01-15",
      description: "Receita futura fictícia",
      idempotency_key: "future-income"
    }
    post recurrences_path, params: {
      category_id: @category.id,
      amount: "900,00",
      due_day: 15,
      starts_on: "2026-01-01",
      budget_month_id: month.id
    }

    get budget_month_path(month)

    assert_response :success
    assert_includes response.body, "Menor saldo diário projetado"
    assert_includes response.body, "R$100,00"
    assert_includes response.body, "entrada e saída no mesmo dia"
    assert_includes response.body, "até 15/01/2026"
    assert_equal 10_000, month.reload.confirmed_balance_cents
  end

  test "projeta até o fim da competência sem entrada futura" do
    post budget_months_path, params: { competence: "2026-01", income: "2000,00", opening_balance: "100,00" }
    month = @household.budget_months.find_by!(competence: Date.new(2026, 1, 1))

    get budget_month_path(month)

    assert_response :success
    assert_includes response.body, "até 31/01/2026"
  end

  test "a tela informa quando o saldo inicial não foi informado" do
    post budget_months_path, params: { competence: "2026-01", income: "2000,00" }
    month = @household.budget_months.find_by!(competence: Date.new(2026, 1, 1))

    get budget_month_path(month)

    assert_response :success
    assert_includes response.body, "Saldo inicial"
    assert_includes response.body, "não informado"
    assert_includes response.body, "Saldo real confirmado"
  end
end
