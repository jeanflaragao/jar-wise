class PotAllocation < ApplicationRecord
  belongs_to :budget_month
  belongs_to :pot

  validates :percentage_bps, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 10_000 }
  validates :allocated_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :pot_id, uniqueness: { scope: :budget_month_id }
end
