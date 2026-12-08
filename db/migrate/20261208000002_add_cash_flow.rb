class AddCashFlow < ActiveRecord::Migration[8.1]
  def change
    add_column :budget_months, :opening_balance_cents, :bigint
    add_check_constraint :budget_months, "opening_balance_cents >= 0", name: "budget_months_opening_balance_nonnegative"

    create_table :cash_movements do |t|
      t.references :household, null: false, foreign_key: true
      t.references :budget_month, null: false, foreign_key: true
      t.references :obligation, index: false, foreign_key: true
      t.string :direction, null: false
      t.bigint :amount_cents, null: false
      t.date :effective_on, null: false
      t.string :state, null: false, default: "planned"
      t.string :description, null: false
      t.string :idempotency_key, null: false
      t.timestamps
    end

    add_index :cash_movements, :idempotency_key, unique: true
    add_index :cash_movements, %i[budget_month_id effective_on]
    add_index :cash_movements, :obligation_id, unique: true, where: "obligation_id IS NOT NULL"
    add_check_constraint :cash_movements, "amount_cents > 0", name: "cash_movements_amount_positive"
    add_check_constraint :cash_movements, "direction in ('inflow', 'outflow')", name: "cash_movements_direction_valid"
    add_check_constraint :cash_movements, "state in ('planned', 'confirmed')", name: "cash_movements_state_valid"
  end
end
