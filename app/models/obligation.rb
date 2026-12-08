class Obligation < ApplicationRecord
  STATUSES = %w[open realized].freeze

  belongs_to :budget_month
  belongs_to :recurrence
  belongs_to :category
  belongs_to :pot
  has_many :cash_movements, dependent: :restrict_with_error

  validates :amount_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :due_on, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :recurrence_id, uniqueness: { scope: :budget_month_id }

  scope :open, -> { where(status: "open") }

  def realized?
    status == "realized"
  end
end
