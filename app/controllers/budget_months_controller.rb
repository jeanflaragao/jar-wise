class BudgetMonthsController < ApplicationController
  before_action :set_budget_month, only: %i[show generate_obligations]

  def new
    @budget_month = BudgetMonth.new(competence: Date.current.beginning_of_month)
  end

  def create
    competence = Date.strptime(params.require(:competence), "%Y-%m").beginning_of_month

    @budget_month = demo_household.budget_months.find_by(competence: competence)
    if @budget_month
      redirect_to budget_month_path(@budget_month), notice: "Mês já aberto; o orçamento existente foi preservado."
      return
    end

    income_cents = parse_money_to_cents(params.require(:income))
    opening_balance_cents = parse_optional_money_to_cents(params[:opening_balance])
    @budget_month = demo_household.budget_months.build(
      competence: competence,
      income_cents: income_cents,
      opening_balance_cents: opening_balance_cents
    )
    BudgetMonth.transaction do
      @budget_month.save!
      @budget_month.allocate_default_pots!
    end
    redirect_to budget_month_path(@budget_month), notice: "Mês aberto com a renda distribuída entre os seis potes."
  rescue ActionController::ParameterMissing, Date::Error, ArgumentError, ActiveRecord::RecordInvalid => error
    @budget_month ||= BudgetMonth.new
    @budget_month.errors.add(:base, error.message)
    render :new, status: :unprocessable_entity
  end

  def show
    @pots = Pot.order(:id)
    @selected_pot = Pot.find_by(slug: params[:pot]) || Pot.find_by!(slug: "necessidades")
    @allocation = @budget_month.pot_allocations.find_by!(pot: @selected_pot)
    @obligations = @budget_month.obligations.where(pot: @selected_pot).order(:due_on, :id)
    @open_cents = @obligations.open.sum(:amount_cents)
    @realized_cents = @obligations.where(status: "realized").sum(:amount_cents)
    @margin_cents = @allocation.allocated_cents - @open_cents - @realized_cents
    @cash_movements = @budget_month.cash_movements.order(:effective_on, :id)
    @planned_inflows = @cash_movements.planned.inflows
    @confirmed_movements = @cash_movements.confirmed
    @confirmed_balance_cents = @budget_month.confirmed_balance_cents
    @entry_movement = @budget_month.cash_movements.build(
      household: @budget_month.household,
      direction: "inflow",
      state: "planned",
      effective_on: @budget_month.competence,
      description: "",
      idempotency_key: SecureRandom.uuid
    )
    @open_obligations = @budget_month.obligations.open.includes(:category).order(:due_on, :id)
  end

  def generate_obligations
    Recurrence.joins(:category).where(categories: { household_id: demo_household.id }).find_each do |recurrence|
      recurrence.generate_for!(@budget_month)
    end
    redirect_to budget_month_path(@budget_month), notice: "Obrigações recorrentes geradas sem duplicação."
  end

  private

  def set_budget_month
    @budget_month = demo_household.budget_months.find(params[:id])
  end

end
