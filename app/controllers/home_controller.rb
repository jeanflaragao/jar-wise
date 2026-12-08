class HomeController < ApplicationController
  def index
    @household = Household.find_by(slug: Household::DEFAULT_SLUG)
    @budget_months = @household&.budget_months&.order(competence: :desc) || []
  end
end
