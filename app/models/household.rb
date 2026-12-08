class Household < ApplicationRecord
  DEFAULT_SLUG = "demo"

  has_many :budget_months, dependent: :destroy
  has_many :categories, dependent: :destroy

  validates :name, :slug, presence: true
  validates :slug, uniqueness: true
end
