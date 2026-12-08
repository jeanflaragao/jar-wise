# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

household = Household.find_or_create_by!(slug: Household::DEFAULT_SLUG) do |record|
  record.name = "Casa demonstração"
end
Pot.seed_defaults!
necessidades = Pot.find_by!(slug: "necessidades")
Category.find_or_create_by!(household: household, name: "Colégio") { |category| category.pot = necessidades }
