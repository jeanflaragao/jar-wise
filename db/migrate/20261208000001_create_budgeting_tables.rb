class CreateBudgetingTables < ActiveRecord::Migration[8.1]
  def change
    create_table :households do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.timestamps
    end
    add_index :households, :slug, unique: true

    create_table :pots do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.timestamps
    end
    add_index :pots, :slug, unique: true

    create_table :budget_months do |t|
      t.references :household, null: false, foreign_key: true
      t.date :competence, null: false
      t.bigint :income_cents, null: false
      t.timestamps
    end
    add_index :budget_months, %i[household_id competence], unique: true
    add_check_constraint :budget_months, "income_cents > 0", name: "budget_months_income_positive"

    create_table :pot_allocations do |t|
      t.references :budget_month, null: false, foreign_key: true
      t.references :pot, null: false, foreign_key: true
      t.integer :percentage_bps, null: false
      t.bigint :allocated_cents, null: false
      t.timestamps
    end
    add_index :pot_allocations, %i[budget_month_id pot_id], unique: true
    add_check_constraint :pot_allocations, "percentage_bps between 0 and 10000", name: "pot_allocations_percentage_range"
    add_check_constraint :pot_allocations, "allocated_cents >= 0", name: "pot_allocations_amount_nonnegative"

    create_table :categories do |t|
      t.references :household, null: false, foreign_key: true
      t.references :pot, null: false, foreign_key: true
      t.string :name, null: false
      t.timestamps
    end
    add_index :categories, %i[household_id name], unique: true

    create_table :recurrences do |t|
      t.references :category, null: false, foreign_key: true
      t.bigint :amount_cents, null: false
      t.integer :due_day, null: false
      t.date :starts_on, null: false
      t.date :ends_on
      t.timestamps
    end
    add_check_constraint :recurrences, "amount_cents > 0", name: "recurrences_amount_positive"
    add_check_constraint :recurrences, "due_day between 1 and 31", name: "recurrences_due_day_range"

    create_table :obligations do |t|
      t.references :budget_month, null: false, foreign_key: true
      t.references :recurrence, null: false, foreign_key: true
      t.references :category, null: false, foreign_key: true
      t.references :pot, null: false, foreign_key: true
      t.date :due_on, null: false
      t.bigint :amount_cents, null: false
      t.string :status, null: false, default: "open"
      t.timestamps
    end
    add_index :obligations, %i[recurrence_id budget_month_id], unique: true
    add_check_constraint :obligations, "amount_cents > 0", name: "obligations_amount_positive"
    add_check_constraint :obligations, "status in ('open', 'realized')", name: "obligations_status_valid"
  end
end
