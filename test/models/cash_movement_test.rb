require "test_helper"

class CashMovementTest < ActiveSupport::TestCase
  setup do
    @household = Household.create!(name: "Casa teste", slug: "cash-#{SecureRandom.hex(4)}")
    Pot.seed_defaults!
    @month = @household.budget_months.create!(
      competence: Date.new(2026, 1, 1),
      income_cents: 200_000,
      opening_balance_cents: nil
    )
  end

  test "saldo inicial ausente permanece não informado e entrada prevista não altera saldo real" do
    movement = @month.cash_movements.create!(
      household: @household,
      direction: "inflow",
      amount_cents: 50_000,
      effective_on: Date.new(2025, 12, 31),
      state: "planned",
      description: "Salário fictício",
      idempotency_key: "salary-planned"
    )

    assert_nil @month.confirmed_balance_cents
    assert_equal 1, @month.cash_movements.planned.inflows.count

    movement.confirm!(amount_cents: 55_000, effective_on: Date.new(2025, 12, 31))

    assert_nil @month.reload.confirmed_balance_cents
  end

  test "guarda nominal e ajuste explícito na confirmação da entrada" do
    @month.update!(opening_balance_cents: 10_000)
    movement = @month.cash_movements.create!(
      household: @household,
      direction: "inflow",
      amount_cents: 50_000,
      effective_on: Date.new(2026, 1, 15),
      state: "planned",
      description: "Entrada fictícia",
      idempotency_key: "income-adjustment"
    )

    movement.confirm!(amount_cents: 55_000, effective_on: Date.new(2026, 1, 16))

    assert_equal 50_000, movement.nominal_amount_cents
    assert_equal 55_000, movement.amount_cents
    assert_equal 5_000, movement.adjustment_cents
  end

  test "confirmação repetida atualiza uma única entrada quando há saldo inicial" do
    @month.update!(opening_balance_cents: 10_000)
    movement = @month.cash_movements.create!(
      household: @household,
      direction: "inflow",
      amount_cents: 50_000,
      effective_on: Date.new(2026, 1, 15),
      state: "planned",
      description: "Entrada fictícia",
      idempotency_key: "income-1"
    )

    movement.confirm!(amount_cents: 55_000, effective_on: Date.new(2025, 12, 31))
    movement.confirm!(amount_cents: 99_000, effective_on: Date.new(2026, 1, 20))

    assert_equal 1, @month.cash_movements.count
    assert_equal 65_000, @month.reload.confirmed_balance_cents
    assert_equal Date.new(2025, 12, 31), movement.reload.effective_on
  end
end
