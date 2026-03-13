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

ActiveRecord::Schema[8.0].define(version: 2026_03_12_202816) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "academic_accesses", primary_key: ["user_id", "cca_id", "role_name_id"], force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "cca_id", null: false
    t.string "role_name_id", null: false
    t.datetime "revoked_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "assigned_by_id"
    t.index ["assigned_by_id"], name: "index_academic_accesses_on_assigned_by_id"
    t.index ["cca_id"], name: "index_academic_accesses_on_cca_id"
    t.index ["revoked_at"], name: "index_academic_accesses_on_revoked_at"
    t.index ["role_name_id"], name: "index_academic_accesses_on_role_name_id"
    t.index ["user_id"], name: "index_academic_accesses_on_user_id"
  end

  create_table "approval_steps", force: :cascade do |t|
    t.string "stage"
    t.string "reviewer_action"
    t.string "comment"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "reviewer_id"
    t.index ["reviewer_action"], name: "index_approval_steps_on_reviewer_action"
    t.index ["reviewer_id"], name: "index_approval_steps_on_reviewer_id"
    t.index ["stage"], name: "index_approval_steps_on_stage"
  end

  create_table "assigned_trainings", primary_key: ["training_id", "user_id"], force: :cascade do |t|
    t.bigint "training_id", null: false
    t.bigint "user_id", null: false
    t.datetime "completed_at", precision: nil, default: -> { "CURRENT_TIMESTAMP" }
    t.datetime "invalidated_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "marker_id"
    t.bigint "creator_id"
    t.index ["creator_id"], name: "index_assigned_trainings_on_creator_id"
    t.index ["invalidated_at"], name: "index_assigned_trainings_on_invalidated_at"
    t.index ["marker_id"], name: "index_assigned_trainings_on_marker_id"
    t.index ["training_id"], name: "index_assigned_trainings_on_training_id"
    t.index ["user_id"], name: "index_assigned_trainings_on_user_id"
  end

  create_table "budget_data", force: :cascade do |t|
    t.decimal "budget"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "budget_id"
    t.bigint "changer_id"
    t.index ["budget_id"], name: "index_budget_data_on_budget_id"
    t.index ["changer_id"], name: "index_budget_data_on_changer_id"
  end

  create_table "budgets", force: :cascade do |t|
    t.string "cost_code"
    t.string "budget_type"
    t.string "purpose"
    t.datetime "removed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "cca_id"
    t.index ["cca_id"], name: "index_budgets_on_cca_id"
    t.index ["cost_code"], name: "index_budgets_on_cost_code", unique: true
    t.index ["removed_at"], name: "index_budgets_on_removed_at"
  end

  create_table "ccas", force: :cascade do |t|
    t.string "title"
    t.string "description"
    t.string "risk_assessment_url"
    t.datetime "removed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["removed_at"], name: "index_ccas_on_removed_at"
  end

  create_table "delayed_jobs", force: :cascade do |t|
    t.integer "priority", default: 0, null: false
    t.integer "attempts", default: 0, null: false
    t.text "handler", null: false
    t.text "last_error"
    t.datetime "run_at"
    t.datetime "locked_at"
    t.datetime "failed_at"
    t.string "locked_by"
    t.string "queue"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.index ["priority", "run_at"], name: "delayed_jobs_priority"
  end

  create_table "item_categories", primary_key: ["item_id", "category"], force: :cascade do |t|
    t.bigint "item_id", null: false
    t.string "category", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_item_categories_on_category"
    t.index ["item_id"], name: "index_item_categories_on_item_id"
  end

  create_table "item_logs", force: :cascade do |t|
    t.string "field_changed"
    t.string "old_value"
    t.string "new_value"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "item_id"
    t.bigint "purchase_id"
    t.bigint "creator_id"
    t.index ["creator_id"], name: "index_item_logs_on_creator_id"
    t.index ["item_id"], name: "index_item_logs_on_item_id"
    t.index ["purchase_id"], name: "index_item_logs_on_purchase_id"
  end

  create_table "items", force: :cascade do |t|
    t.string "product_code"
    t.string "description"
    t.string "product_url"
    t.decimal "quantity"
    t.decimal "unit_cost"
    t.boolean "vat_included"
    t.string "currency", default: "GBP"
    t.datetime "removed_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "purchase_id"
    t.index ["purchase_id"], name: "index_items_on_purchase_id"
    t.index ["removed_at"], name: "index_items_on_removed_at"
  end

  create_table "memberships", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "cca_id", null: false
    t.string "role_name_id"
    t.bigint "assigned_by_id"
    t.datetime "revoked_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["assigned_by_id"], name: "index_memberships_on_assigned_by_id"
    t.index ["cca_id"], name: "index_memberships_on_cca_id"
    t.index ["revoked_at"], name: "index_memberships_on_revoked_at"
    t.index ["user_id"], name: "index_memberships_on_active_user", unique: true, where: "(revoked_at IS NULL)"
    t.index ["user_id"], name: "index_memberships_on_user_id"
  end

  create_table "notifications", force: :cascade do |t|
    t.string "title"
    t.string "message"
    t.boolean "cleared", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "purchase_logs", force: :cascade do |t|
    t.string "field_changed"
    t.string "old_value"
    t.string "new_value"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "purchase_id"
    t.bigint "creator_id"
    t.index ["creator_id"], name: "index_purchase_logs_on_creator_id"
    t.index ["purchase_id"], name: "index_purchase_logs_on_purchase_id"
  end

  create_table "purchases", force: :cascade do |t|
    t.string "brief_description"
    t.string "purpose"
    t.string "risk_assessment_url"
    t.string "technical_file_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "requestor_id"
    t.bigint "cca_id"
    t.bigint "approval_step_id"
    t.bigint "supplier_id"
    t.bigint "budget_id"
    t.string "status", default: "draft", null: false
    t.index ["approval_step_id"], name: "index_purchases_on_approval_step_id"
    t.index ["budget_id"], name: "index_purchases_on_budget_id"
    t.index ["cca_id"], name: "index_purchases_on_cca_id"
    t.index ["requestor_id"], name: "index_purchases_on_requestor_id"
    t.index ["status"], name: "index_purchases_on_status"
    t.index ["supplier_id"], name: "index_purchases_on_supplier_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.string "session_id", null: false
    t.text "data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "cas_ticket"
    t.index ["cas_ticket"], name: "index_sessions_on_cas_ticket"
    t.index ["session_id"], name: "index_sessions_on_session_id", unique: true
    t.index ["updated_at"], name: "index_sessions_on_updated_at"
  end

  create_table "staff_accesses", primary_key: ["role", "user_id"], force: :cascade do |t|
    t.string "role", null: false
    t.bigint "user_id", null: false
    t.datetime "revoked_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["revoked_at"], name: "index_staff_accesses_on_revoked_at"
    t.index ["role"], name: "index_staff_accesses_on_role"
    t.index ["user_id"], name: "index_staff_accesses_on_user_id"
  end

  create_table "supplier_logs", force: :cascade do |t|
    t.string "field_changed"
    t.string "old_value"
    t.string "new_value"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "supplier_id"
    t.bigint "creator_id"
    t.index ["creator_id"], name: "index_supplier_logs_on_creator_id"
    t.index ["supplier_id"], name: "index_supplier_logs_on_supplier_id"
  end

  create_table "suppliers", force: :cascade do |t|
    t.string "supplier_name"
    t.string "supplier_code"
    t.boolean "trusted"
    t.datetime "deleted_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["deleted_at"], name: "index_suppliers_on_deleted_at"
    t.index ["trusted"], name: "index_suppliers_on_trusted"
  end

  create_table "team_roles", primary_key: "role_name", id: :string, force: :cascade do |t|
    t.string "role_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "training_modules", force: :cascade do |t|
    t.string "title"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "user_notifications", primary_key: ["receiver_id", "notification_id"], force: :cascade do |t|
    t.bigint "receiver_id", null: false
    t.bigint "notification_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["notification_id"], name: "index_user_notifications_on_notification_id"
    t.index ["receiver_id"], name: "index_user_notifications_on_receiver_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "username"
    t.string "first_name"
    t.string "surname"
    t.string "email"
    t.string "user_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.string "uid"
    t.string "mail"
    t.index ["email"], name: "index_users_on_email"
  end

  add_foreign_key "academic_accesses", "ccas"
  add_foreign_key "academic_accesses", "team_roles", column: "role_name_id", primary_key: "role_name"
  add_foreign_key "academic_accesses", "users"
  add_foreign_key "academic_accesses", "users", column: "assigned_by_id"
  add_foreign_key "approval_steps", "users", column: "reviewer_id"
  add_foreign_key "assigned_trainings", "training_modules", column: "training_id"
  add_foreign_key "assigned_trainings", "users"
  add_foreign_key "assigned_trainings", "users", column: "creator_id"
  add_foreign_key "assigned_trainings", "users", column: "marker_id"
  add_foreign_key "budget_data", "budgets"
  add_foreign_key "budget_data", "users", column: "changer_id"
  add_foreign_key "budgets", "ccas"
  add_foreign_key "item_categories", "items"
  add_foreign_key "item_logs", "items"
  add_foreign_key "item_logs", "purchases"
  add_foreign_key "item_logs", "users", column: "creator_id"
  add_foreign_key "items", "purchases"
  add_foreign_key "memberships", "ccas"
  add_foreign_key "memberships", "team_roles", column: "role_name_id", primary_key: "role_name"
  add_foreign_key "memberships", "users"
  add_foreign_key "memberships", "users", column: "assigned_by_id"
  add_foreign_key "purchase_logs", "purchases"
  add_foreign_key "purchase_logs", "users", column: "creator_id"
  add_foreign_key "purchases", "approval_steps"
  add_foreign_key "purchases", "budgets"
  add_foreign_key "purchases", "ccas"
  add_foreign_key "purchases", "suppliers"
  add_foreign_key "purchases", "users", column: "requestor_id"
  add_foreign_key "staff_accesses", "users"
  add_foreign_key "supplier_logs", "suppliers"
  add_foreign_key "supplier_logs", "users", column: "creator_id"
  add_foreign_key "user_notifications", "notifications"
  add_foreign_key "user_notifications", "users", column: "receiver_id"
end
