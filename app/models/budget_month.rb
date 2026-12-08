class BudgetMonth < ApplicationRecord
  belongs_to :household
  has_many :pot_allocations, dependent: :destroy
  has_many :obligations, dependent: :destroy

  validates :competence, :income_cents, presence: true
  validates :competence, uniqueness: { scope: :household_id }
  validates :income_cents, numericality: { only_integer: true, greater_than: 0 }

  def allocate_default_pots!
    allocate!(percentages: Pot::DEFAULT_ALLOCATION_BPS)
  end

  def allocate!(percentages:)
    validate_allocation_input!(percentages)
    pots = Pot.where(slug: percentages.keys).index_by(&:slug)
    raise ArgumentError, "todos os potes padrão devem existir" unless pots.size == percentages.size

    shares = percentages.map do |slug, percentage_bps|
      exact_numerator = income_cents * percentage_bps
      [slug, exact_numerator / 10_000, exact_numerator % 10_000]
    end
    cents_to_distribute = income_cents - shares.sum { |_, cents, _| cents }
    winners = shares.sort_by { |slug, _, remainder| [-remainder, Pot::DEFAULT_ALLOCATION_BPS.keys.index(slug)] }
    bonus_slugs = winners.first(cents_to_distribute).map(&:first)

    transaction do
      shares.each do |slug, cents, _remainder|
        PotAllocation.create_or_find_by!(budget_month: self, pot: pots.fetch(slug)) do |allocation|
          allocation.percentage_bps = percentages.fetch(slug)
          allocation.allocated_cents = cents + (bonus_slugs.include?(slug) ? 1 : 0)
        end
      end
      pot_allocations.each do |allocation|
        next unless percentages.key?(allocation.pot.slug)

        slug = allocation.pot.slug
        cents = shares.fetch(shares.index { |share| share.first == slug })[1]
        allocation.update!(percentage_bps: percentages.fetch(slug), allocated_cents: cents + (bonus_slugs.include?(slug) ? 1 : 0))
      end
    end
  end

  def open_obligations_for(pot)
    obligations.where(pot: pot, status: "open").sum(:amount_cents)
  end

  private

  def validate_allocation_input!(percentages)
    raise ArgumentError, "a renda deve ser positiva" unless income_cents.to_i.positive?
    raise ArgumentError, "os percentuais devem ser pontos-base inteiros" unless percentages.values.all? { |value| value.is_a?(Integer) && value.between?(0, 10_000) }
    raise ArgumentError, "os percentuais devem somar 10000 pontos-base" unless percentages.values.sum == 10_000
    raise ArgumentError, "os seis potes padrão são obrigatórios" unless percentages.keys == Pot::DEFAULT_ALLOCATION_BPS.keys
  end
end
