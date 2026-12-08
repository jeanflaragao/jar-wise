class Category < ApplicationRecord
  belongs_to :household
  belongs_to :pot
  has_many :recurrences, dependent: :restrict_with_error

  validates :name, presence: true
  validates :name, uniqueness: { scope: :household_id }
end
