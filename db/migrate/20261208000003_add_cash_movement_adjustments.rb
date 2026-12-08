class AddCashMovementAdjustments < ActiveRecord::Migration[8.1]
  def change
    add_column :cash_movements, :nominal_amount_cents, :bigint
    add_column :cash_movements, :adjustment_cents, :bigint, null: false, default: 0

    reversible do |direction|
      direction.up do
        execute "UPDATE cash_movements SET nominal_amount_cents = amount_cents WHERE nominal_amount_cents IS NULL"
      end
    end

    change_column_null :cash_movements, :nominal_amount_cents, false
    add_check_constraint :cash_movements, "nominal_amount_cents > 0", name: "cash_movements_nominal_amount_positive"
    add_check_constraint :cash_movements, "adjustment_cents = amount_cents - nominal_amount_cents", name: "cash_movements_adjustment_consistent"
  end
end
