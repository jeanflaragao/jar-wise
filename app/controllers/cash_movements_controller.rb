class CashMovementsController < ApplicationController
  before_action :set_budget_month

  def create
    movement = @budget_month.cash_movements.find_by(idempotency_key: movement_params[:idempotency_key])
    if movement
      message = matching_planned_inflow?(movement) ?
        { notice: "Entrada já cadastrada; nenhuma duplicação foi criada." } :
        { alert: "A chave de idempotência já foi usada por outro movimento." }
      redirect_to budget_month_path(@budget_month), **message
      return
    end

    @budget_month.cash_movements.create!(
      household: @budget_month.household,
      direction: "inflow",
      state: "planned",
      amount_cents: parse_money_to_cents(movement_params[:amount]),
      nominal_amount_cents: parse_money_to_cents(movement_params[:amount]),
      effective_on: Date.strptime(movement_params[:effective_on], "%Y-%m-%d"),
      description: movement_params[:description],
      idempotency_key: movement_params[:idempotency_key]
    )
    redirect_to budget_month_path(@budget_month), notice: "Entrada prevista cadastrada como estimativa."
  rescue ActionController::ParameterMissing, Date::Error, ArgumentError, ActiveRecord::RecordInvalid => error
    redirect_to budget_month_path(@budget_month), alert: error.message
  rescue ActiveRecord::RecordNotUnique
    movement = CashMovement.find_by(idempotency_key: movement_params[:idempotency_key])
    message = movement && matching_planned_inflow?(movement) ?
      "Entrada já cadastrada; nenhuma duplicação foi criada." :
      "A chave de idempotência já foi usada por outro mês ou fluxo."
    redirect_to budget_month_path(@budget_month), alert: message
  end

  def confirm
    movement = @budget_month.cash_movements.find(params[:movement_id])
    movement.confirm!(
      amount_cents: parse_money_to_cents(params.require(:amount)),
      effective_on: Date.strptime(params.require(:effective_on), "%Y-%m-%d")
    )
    redirect_to budget_month_path(@budget_month), notice: "Entrada confirmada no caixa real."
  rescue ActionController::ParameterMissing, Date::Error, ArgumentError, ActiveRecord::RecordInvalid => error
    redirect_to budget_month_path(@budget_month), alert: error.message
  end

  def create_payment
    idempotency_key = params.require(:idempotency_key)
    obligation = @budget_month.obligations.find(params.require(:obligation_id))
    movement = CashMovement.confirm_payment!(
      budget_month: @budget_month,
      obligation: obligation,
      amount_cents: parse_money_to_cents(params.require(:amount)),
      effective_on: Date.strptime(params.require(:effective_on), "%Y-%m-%d"),
      idempotency_key: idempotency_key
    )
    notice = movement.obligation&.realized? ? "Pagamento confirmado; a obrigação foi liquidada." : "Pagamento já confirmado anteriormente."
    redirect_to budget_month_path(@budget_month), notice: notice
  rescue ActionController::ParameterMissing, Date::Error, ArgumentError, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound => error
    redirect_to budget_month_path(@budget_month), alert: error.message
  rescue ActiveRecord::RecordNotUnique
    redirect_to budget_month_path(@budget_month), alert: "A confirmação concorreu com outro movimento; a chave já pertence a outro fluxo."
  end

  private

  def set_budget_month
    @budget_month = demo_household.budget_months.find(params[:budget_month_id] || params[:id])
  end

  def movement_params
    params.permit(:amount, :effective_on, :description, :idempotency_key)
  end

  def matching_planned_inflow?(movement)
    movement.household_id == @budget_month.household_id &&
      movement.budget_month_id == @budget_month.id &&
      movement.direction == "inflow" && movement.state == "planned"
  end
end
