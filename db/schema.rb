# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_08_000003) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "budget_months", force: :cascade do |t|
    t.date "competence", null: false
    t.datetime "created_at", null: false
    t.bigint "household_id", null: false
    t.bigint "income_cents", null: false
    t.bigint "opening_balance_cents"
    t.datetime "updated_at", null: false
    t.index ["household_id", "competence"], name: "index_budget_months_on_household_id_and_competence", unique: true
    t.index ["household_id"], name: "index_budget_months_on_household_id"
    t.check_constraint "income_cents > 0", name: "budget_months_income_positive"
    t.check_constraint "opening_balance_cents >= 0", name: "budget_months_opening_balance_nonnegative"
  end

  create_table "cash_movements", force: :cascade do |t|
    t.bigint "adjustment_cents", default: 0, null: false
    t.bigint "amount_cents", null: false
    t.bigint "budget_month_id", null: false
    t.datetime "created_at", null: false
    t.string "description", null: false
    t.string "direction", null: false
    t.date "effective_on", null: false
    t.bigint "household_id", null: false
    t.string "idempotency_key", null: false
    t.bigint "nominal_amount_cents", null: false
    t.bigint "obligation_id"
    t.string "state", default: "planned", null: false
    t.datetime "updated_at", null: false
    t.index ["budget_month_id", "effective_on"], name: "index_cash_movements_on_budget_month_id_and_effective_on"
    t.index ["budget_month_id"], name: "index_cash_movements_on_budget_month_id"
    t.index ["household_id"], name: "index_cash_movements_on_household_id"
    t.index ["idempotency_key"], name: "index_cash_movements_on_idempotency_key", unique: true
    t.index ["obligation_id"], name: "index_cash_movements_on_obligation_id", unique: true, where: "(obligation_id IS NOT NULL)"
    t.check_constraint "adjustment_cents = (amount_cents - nominal_amount_cents)", name: "cash_movements_adjustment_consistent"
    t.check_constraint "amount_cents > 0", name: "cash_movements_amount_positive"
    t.check_constraint "direction::text = ANY (ARRAY['inflow'::character varying::text, 'outflow'::character varying::text])", name: "cash_movements_direction_valid"
    t.check_constraint "nominal_amount_cents > 0", name: "cash_movements_nominal_amount_positive"
    t.check_constraint "state::text = ANY (ARRAY['planned'::character varying::text, 'confirmed'::character varying::text])", name: "cash_movements_state_valid"
  end

  create_table "categories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "household_id", null: false
    t.string "name", null: false
    t.bigint "pot_id", null: false
    t.datetime "updated_at", null: false
    t.index ["household_id", "name"], name: "index_categories_on_household_id_and_name", unique: true
    t.index ["household_id"], name: "index_categories_on_household_id"
    t.index ["pot_id"], name: "index_categories_on_pot_id"
  end

  create_table "households", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_households_on_slug", unique: true
  end

  create_table "obligations", force: :cascade do |t|
    t.bigint "amount_cents", null: false
    t.bigint "budget_month_id", null: false
    t.bigint "category_id", null: false
    t.datetime "created_at", null: false
    t.date "due_on", null: false
    t.bigint "pot_id", null: false
    t.bigint "recurrence_id", null: false
    t.string "status", default: "open", null: false
    t.datetime "updated_at", null: false
    t.index ["budget_month_id"], name: "index_obligations_on_budget_month_id"
    t.index ["category_id"], name: "index_obligations_on_category_id"
    t.index ["pot_id"], name: "index_obligations_on_pot_id"
    t.index ["recurrence_id", "budget_month_id"], name: "index_obligations_on_recurrence_id_and_budget_month_id", unique: true
    t.index ["recurrence_id"], name: "index_obligations_on_recurrence_id"
    t.check_constraint "amount_cents > 0", name: "obligations_amount_positive"
    t.check_constraint "status::text = ANY (ARRAY['open'::character varying::text, 'realized'::character varying::text])", name: "obligations_status_valid"
  end

  create_table "pot_allocations", force: :cascade do |t|
    t.bigint "allocated_cents", null: false
    t.bigint "budget_month_id", null: false
    t.datetime "created_at", null: false
    t.integer "percentage_bps", null: false
    t.bigint "pot_id", null: false
    t.datetime "updated_at", null: false
    t.index ["budget_month_id", "pot_id"], name: "index_pot_allocations_on_budget_month_id_and_pot_id", unique: true
    t.index ["budget_month_id"], name: "index_pot_allocations_on_budget_month_id"
    t.index ["pot_id"], name: "index_pot_allocations_on_pot_id"
    t.check_constraint "allocated_cents >= 0", name: "pot_allocations_amount_nonnegative"
    t.check_constraint "percentage_bps >= 0 AND percentage_bps <= 10000", name: "pot_allocations_percentage_range"
  end

  create_table "pots", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_pots_on_slug", unique: true
  end

  create_table "recurrences", force: :cascade do |t|
    t.bigint "amount_cents", null: false
    t.bigint "category_id", null: false
    t.datetime "created_at", null: false
    t.integer "due_day", null: false
    t.date "ends_on"
    t.date "starts_on", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_recurrences_on_category_id"
    t.check_constraint "amount_cents > 0", name: "recurrences_amount_positive"
    t.check_constraint "due_day >= 1 AND due_day <= 31", name: "recurrences_due_day_range"
  end

  add_foreign_key "budget_months", "households"
  add_foreign_key "cash_movements", "budget_months"
  add_foreign_key "cash_movements", "households"
  add_foreign_key "cash_movements", "obligations"
  add_foreign_key "categories", "households"
  add_foreign_key "categories", "pots"
  add_foreign_key "obligations", "budget_months"
  add_foreign_key "obligations", "categories"
  add_foreign_key "obligations", "pots"
  add_foreign_key "obligations", "recurrences"
  add_foreign_key "pot_allocations", "budget_months"
  add_foreign_key "pot_allocations", "pots"
  add_foreign_key "recurrences", "categories"
end
