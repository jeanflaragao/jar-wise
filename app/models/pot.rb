class Pot < ApplicationRecord
  DEFAULT_ALLOCATION_BPS = {
    "necessidades" => 5_500,
    "poupanca-de-longo-prazo" => 1_000,
    "diversao" => 1_000,
    "educacao" => 1_000,
    "liberdade-financeira" => 1_000,
    "doacoes" => 500
  }.freeze

  has_many :categories, dependent: :restrict_with_error
  has_many :pot_allocations, dependent: :restrict_with_error
  has_many :obligations, dependent: :restrict_with_error

  validates :name, :slug, presence: true
  validates :slug, uniqueness: true

  def self.seed_defaults!
    names = {
      "necessidades" => "Necessidades",
      "poupanca-de-longo-prazo" => "Poupança de longo prazo",
      "diversao" => "Diversão",
      "educacao" => "Educação",
      "liberdade-financeira" => "Liberdade financeira",
      "doacoes" => "Doações"
    }

    DEFAULT_ALLOCATION_BPS.each_key do |slug|
      find_or_create_by!(slug: slug) { |pot| pot.name = names.fetch(slug) }
    end
  end
end
