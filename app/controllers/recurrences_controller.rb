class RecurrencesController < ApplicationController
  def new
    @recurrence = Recurrence.new(starts_on: Date.current.beginning_of_month)
    @categories = demo_household.categories.includes(:pot).order(:name)
    @budget_months = demo_household.budget_months.order(competence: :desc)
  end

  def create
    category = demo_household.categories.find(params.require(:category_id))
    @recurrence = category.recurrences.new(
      amount_cents: parse_money_to_cents(params.require(:amount)),
      due_day: params.require(:due_day),
      starts_on: Date.strptime(params.require(:starts_on), "%Y-%m-%d"),
      ends_on: params[:ends_on].presence && Date.strptime(params[:ends_on], "%Y-%m-%d")
    )
    budget_month = if params[:budget_month_id].present?
      demo_household.budget_months.find(params[:budget_month_id])
    end

    Recurrence.transaction do
      @recurrence.save!
      @recurrence.generate_for!(budget_month) if budget_month
    end

    destination = budget_month ? budget_month_path(budget_month) : root_path
    redirect_to destination, notice: "Recorrência cadastrada#{params[:budget_month_id].present? ? ' e obrigação gerada no mês selecionado' : ''}."
  rescue ActionController::ParameterMissing, Date::Error, ArgumentError, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound => error
    @categories = demo_household.categories.includes(:pot).order(:name)
    @budget_months = demo_household.budget_months.order(competence: :desc)
    @recurrence ||= Recurrence.new
    @recurrence.errors.add(:base, error.message)
    render :new, status: :unprocessable_entity
  end

end
