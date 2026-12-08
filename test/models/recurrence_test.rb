require "test_helper"

class RecurrenceTest < ActiveSupport::TestCase
  setup do
    @household = Household.create!(name: "Casa teste", slug: "recurrence-#{SecureRandom.hex(4)}")
    Pot.seed_defaults!
    @pot = Pot.find_by!(slug: "necessidades")
    @category = @household.categories.create!(name: "Colégio", pot: @pot)
    @month = @household.budget_months.create!(competence: Date.new(2026, 2, 1), income_cents: 100_000)
    @month.allocate_default_pots!
  end

  test "gera obrigação no último dia quando o dia não existe" do
    recurrence = @category.recurrences.create!(amount_cents: 12_345, due_day: 31, starts_on: Date.new(2026, 1, 1))
    obligation = recurrence.generate_for!(@month)

    assert_equal Date.new(2026, 2, 28), obligation.due_on
    assert_equal @pot, obligation.pot
  end

  test "gerar duas vezes não duplica a obrigação" do
    recurrence = @category.recurrences.create!(amount_cents: 12_345, due_day: 1, starts_on: Date.new(2026, 1, 1))

    2.times { recurrence.generate_for!(@month) }

    assert_equal 1, @month.obligations.count
  end

  test "não gera obrigação para competência de outra família" do
    other_household = Household.create!(name: "Outra casa", slug: "outra-#{SecureRandom.hex(4)}")
    other_month = other_household.budget_months.create!(competence: Date.new(2026, 3, 1), income_cents: 100_000)

    recurrence = @category.recurrences.create!(amount_cents: 12_345, due_day: 1, starts_on: Date.new(2026, 1, 1))

    error = assert_raises(ArgumentError) { recurrence.generate_for!(other_month) }

    assert_match "mesma família", error.message
    assert_empty other_month.obligations
  end

  test "limita o vencimento ao último dia de competências com meses diferentes" do
    recurrence = @category.recurrences.create!(amount_cents: 12_345, due_day: 31, starts_on: Date.new(2026, 1, 1))

    {
      Date.new(2026, 4, 1) => Date.new(2026, 4, 30),
      Date.new(2026, 11, 1) => Date.new(2026, 11, 30),
      Date.new(2028, 2, 1) => Date.new(2028, 2, 29)
    }.each do |competence, expected_due_on|
      month = @household.budget_months.create!(competence: competence, income_cents: 100_000)

      assert_equal expected_due_on, recurrence.generate_for!(month).due_on
    end
  end

  test "rejeita estado de obrigação fora do primeiro corte" do
    recurrence = @category.recurrences.create!(amount_cents: 12_345, due_day: 1, starts_on: Date.new(2026, 1, 1))
    obligation = @month.obligations.build(
      recurrence: recurrence,
      category: @category,
      pot: @pot,
      amount_cents: 12_345,
      due_on: Date.new(2026, 2, 1),
      status: "pending"
    )

    assert_not obligation.valid?
    assert_includes obligation.errors.details[:status].map { |error| error[:error] }, :inclusion
  end
end
