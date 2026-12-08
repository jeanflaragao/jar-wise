class CashMovement < ApplicationRecord
  DIRECTIONS = %w[inflow outflow].freeze
  STATES = %w[planned confirmed].freeze

  belongs_to :household
  belongs_to :budget_month
  belongs_to :obligation, optional: true

  scope :confirmed, -> { where(state: "confirmed") }
  scope :planned, -> { where(state: "planned") }
  scope :inflows, -> { where(direction: "inflow") }
  scope :outflows, -> { where(direction: "outflow") }

  validates :direction, inclusion: { in: DIRECTIONS }
  validates :state, inclusion: { in: STATES }
  validates :amount_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :nominal_amount_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :adjustment_cents, numericality: { only_integer: true }
  validates :effective_on, :description, :idempotency_key, presence: true
  validate :planned_movements_are_inflows
  validate :same_household_as_budget_month
  validate :obligation_belongs_to_budget_month
  before_validation :populate_adjustment

  def confirm!(amount_cents:, effective_on:)
    with_lock do
      return self if confirmed?

      raise ArgumentError, "somente entradas previstas podem ser confirmadas" unless direction == "inflow" && state == "planned"

      update!(
        amount_cents: amount_cents,
        adjustment_cents: amount_cents - nominal_amount_cents,
        effective_on: effective_on,
        state: "confirmed"
      )
    end
    self
  end

  def confirmed?
    state == "confirmed"
  end

  def self.confirm_payment!(budget_month:, obligation:, amount_cents:, effective_on:, idempotency_key:)
    validate_payment_target!(budget_month: budget_month, obligation: obligation, amount_cents: amount_cents, effective_on: effective_on, idempotency_key: idempotency_key)

    transaction do
      existing = lock.find_by(idempotency_key: idempotency_key)
      if existing
        return matching_payment!(existing, budget_month: budget_month, obligation: obligation)
      end

      obligation.with_lock do
        existing = where(obligation_id: obligation.id).lock.first
        return matching_payment!(existing, budget_month: budget_month, obligation: obligation) if existing

        movement = create!(
          household: budget_month.household,
          budget_month: budget_month,
          obligation: obligation,
          direction: "outflow",
          amount_cents: amount_cents,
          nominal_amount_cents: obligation.amount_cents,
          adjustment_cents: amount_cents - obligation.amount_cents,
          effective_on: effective_on,
          state: "confirmed",
          description: "Pagamento: #{obligation.category.name}",
          idempotency_key: idempotency_key
        )
        obligation.update!(status: "realized")
        movement
      end
    end
  rescue ActiveRecord::RecordNotUnique
    existing = find_by(idempotency_key: idempotency_key)
    raise ArgumentError, "a chave de idempotência já foi usada por outro movimento" unless existing

    matching_payment!(existing, budget_month: budget_month, obligation: obligation)
  end

  def self.validate_payment_target!(budget_month:, obligation:, amount_cents:, effective_on:, idempotency_key:)
    unless budget_month.persisted? && obligation.persisted? && obligation.budget_month_id == budget_month.id &&
      obligation.budget_month.household_id == budget_month.household_id
      raise ArgumentError, "a obrigação não pertence à mesma família e competência"
    end

    raise ArgumentError, "o pagamento deve ter valor positivo em centavos" unless amount_cents.is_a?(Integer) && amount_cents.positive?
    raise ArgumentError, "a data efetiva é obrigatória" unless effective_on.is_a?(Date)
    raise ArgumentError, "a chave de idempotência é obrigatória" if idempotency_key.blank?
  end

  def self.matching_payment!(movement, budget_month:, obligation:)
    matches = movement.household_id == budget_month.household_id &&
      movement.budget_month_id == budget_month.id &&
      movement.obligation_id == obligation.id &&
      movement.direction == "outflow" && movement.state == "confirmed"
    return movement if matches

    raise ArgumentError, "a chave de idempotência já foi usada por outro movimento"
  end

  private

  def planned_movements_are_inflows
    return unless state == "planned" && direction.present?

    errors.add(:state, "previsto só pode ser usado para entradas") unless direction == "inflow"
  end

  def same_household_as_budget_month
    return if household.blank? || budget_month.blank?
    return if household_id == budget_month.household_id

    errors.add(:budget_month, "deve pertencer à mesma família")
  end

  def obligation_belongs_to_budget_month
    return if obligation.blank? || budget_month.blank?
    return if obligation.budget_month_id == budget_month_id

    errors.add(:obligation, "deve pertencer à mesma competência")
  end

  def populate_adjustment
    self.nominal_amount_cents ||= amount_cents
    self.adjustment_cents = amount_cents.to_i - nominal_amount_cents.to_i if amount_cents.present? && nominal_amount_cents.present?
  end
end
