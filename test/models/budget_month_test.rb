require "test_helper"

class BudgetMonthTest < ActiveSupport::TestCase
  setup do
    @household = Household.create!(name: "Casa teste", slug: "teste-#{SecureRandom.hex(4)}")
    Pot.seed_defaults!
    @month = @household.budget_months.create!(competence: Date.new(2026, 1, 1), income_cents: 2_001)
  end

  test "distribui toda a renda sem perder centavos" do
    @month.allocate_default_pots!

    assert_equal 2_001, @month.pot_allocations.sum(:allocated_cents)
    assert_equal(
      {
        "necessidades" => 1_101,
        "poupanca-de-longo-prazo" => 200,
        "diversao" => 200,
        "educacao" => 200,
        "liberdade-financeira" => 200,
        "doacoes" => 100
      },
      @month.pot_allocations.includes(:pot).to_h { |allocation| [allocation.pot.slug, allocation.allocated_cents] }
    )
  end

  test "arredonda um centavo para o pote de maior resto de forma determinística" do
    @month.update!(income_cents: 1)
    @month.allocate_default_pots!

    assert_equal 1, @month.pot_allocations.find_by!(pot: Pot.find_by!(slug: "necessidades")).allocated_cents
    assert_equal 1, @month.pot_allocations.sum(:allocated_cents)
  end

  test "rejeita renda inválida e percentuais que não fecham" do
    @month.income_cents = 0
    assert_raises(ArgumentError) { @month.allocate_default_pots! }

    @month.income_cents = 1_000
    invalid = Pot::DEFAULT_ALLOCATION_BPS.merge("doacoes" => 501)
    assert_raises(ArgumentError) { @month.allocate!(percentages: invalid) }
  end
end
