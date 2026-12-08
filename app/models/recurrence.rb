class Recurrence < ApplicationRecord
  belongs_to :category
  has_many :obligations, dependent: :restrict_with_error

  validates :amount_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :due_day, numericality: { only_integer: true, in: 1..31 }
  validates :starts_on, presence: true
  validate :ends_on_after_start

  def active_for?(budget_month)
    starts_on <= budget_month.competence && (ends_on.nil? || ends_on >= budget_month.competence)
  end

  def generate_for!(budget_month)
    validate_household!(budget_month)
    return unless active_for?(budget_month)

    last_day = budget_month.competence.end_of_month.day
    due_on = Date.new(budget_month.competence.year, budget_month.competence.month, [due_day, last_day].min)
    obligation = Obligation.find_or_initialize_by(recurrence: self, budget_month: budget_month)
    return obligation if obligation.persisted?

    obligation.assign_attributes(
      category: category,
      pot: category.pot,
      amount_cents: amount_cents,
      due_on: due_on,
      status: "open"
    )
    obligation.save!
    obligation
  rescue ActiveRecord::RecordNotUnique
    Obligation.find_by!(recurrence: self, budget_month: budget_month)
  end

  private

  def validate_household!(budget_month)
    unless budget_month.is_a?(BudgetMonth) && budget_month.household_id == category.household_id
      raise ArgumentError, "a competência deve pertencer à mesma família da categoria"
    end
  end

  def ends_on_after_start
    return if starts_on.blank? || ends_on.blank? || ends_on >= starts_on

    errors.add(:ends_on, "deve ser igual ou posterior ao início")
  end
end
