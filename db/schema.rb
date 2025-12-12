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

ActiveRecord::Schema[7.1].define(version: 2025_12_12_133519) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "api_keys", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.string "token", null: false
    t.string "status", default: "active", null: false
    t.datetime "last_used_at"
    t.datetime "expires_at"
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id"], name: "index_api_keys_on_project_id"
    t.index ["status"], name: "index_api_keys_on_status"
    t.index ["token"], name: "index_api_keys_on_token", unique: true
  end

  create_table "b2b_leads", force: :cascade do |t|
    t.string "company_name", null: false
    t.string "contact_name", null: false
    t.string "email", null: false
    t.string "phone"
    t.text "message"
    t.string "industry"
    t.string "company_size"
    t.string "status", default: "new", null: false
    t.text "notes"
    t.string "source", default: "landing_page"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_b2b_leads_on_created_at"
    t.index ["email"], name: "index_b2b_leads_on_email"
    t.index ["status"], name: "index_b2b_leads_on_status"
  end

  create_table "classification_requests", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "api_key_id", null: false
    t.bigint "industry_id"
    t.text "request_text", null: false
    t.string "status", default: "ok", null: false
    t.decimal "score", precision: 6, scale: 3
    t.jsonb "meta_data", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "job_id"
    t.string "job_status", default: "sync", null: false
    t.datetime "webhook_delivered_at"
    t.integer "webhook_response_code"
    t.text "webhook_error"
    t.integer "retry_count", default: 0, null: false
    t.datetime "started_at"
    t.datetime "completed_at"
    t.index ["api_key_id"], name: "index_classification_requests_on_api_key_id"
    t.index ["created_at"], name: "index_classification_requests_on_created_at"
    t.index ["industry_id"], name: "index_classification_requests_on_industry_id"
    t.index ["job_id"], name: "index_classification_requests_on_job_id", unique: true
    t.index ["job_status"], name: "index_classification_requests_on_job_status"
    t.index ["project_id", "job_status"], name: "index_classification_requests_on_project_id_and_job_status"
    t.index ["project_id"], name: "index_classification_requests_on_project_id"
    t.index ["status"], name: "index_classification_requests_on_status"
  end

  create_table "industries", force: :cascade do |t|
    t.string "name", null: false
    t.string "code"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "embedding", default: {}
    t.string "external_id"
    t.jsonb "search_terms", default: []
    t.string "category"
    t.index "lower((name)::text)", name: "index_industries_on_lower_name", unique: true
    t.index ["code"], name: "index_industries_on_code", unique: true
    t.index ["embedding"], name: "index_industries_on_embedding", using: :gin
    t.index ["external_id"], name: "index_industries_on_external_id", unique: true
  end

  create_table "industry_embeddings", force: :cascade do |t|
    t.bigint "industry_id", null: false
    t.string "term"
    t.jsonb "embedding"
    t.string "industry_name"
    t.string "category"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["industry_id"], name: "index_industry_embeddings_on_industry_id"
    t.index ["term"], name: "index_industry_embeddings_on_term"
  end

  create_table "project_industries", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "industry_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["industry_id"], name: "index_project_industries_on_industry_id"
    t.index ["project_id", "industry_id"], name: "index_project_industries_on_project_id_and_industry_id", unique: true
    t.index ["project_id"], name: "index_project_industries_on_project_id"
  end

  create_table "projects", force: :cascade do |t|
    t.string "name"
    t.string "status"
    t.integer "api_rate_limit"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "webhook_url"
    t.string "webhook_secret"
    t.integer "active_jobs_count", default: 0, null: false
    t.integer "max_queue_size", default: 10, null: false
    t.boolean "webhook_enabled", default: false, null: false
    t.index ["webhook_url"], name: "index_projects_on_webhook_url"
  end

  create_table "request_classification_logs", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "api_key_id"
    t.text "request_text", null: false
    t.jsonb "raw_response_json", default: {}, null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "response_payload", default: {}
    t.jsonb "validator_logs", default: []
    t.jsonb "pipeline_steps", default: []
    t.index ["api_key_id"], name: "index_request_classification_logs_on_api_key_id"
    t.index ["created_at"], name: "index_request_classification_logs_on_created_at"
    t.index ["project_id"], name: "index_request_classification_logs_on_project_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.integer "failed_attempts", default: 0, null: false
    t.string "unlock_token"
    t.datetime "locked_at"
    t.string "encrypted_otp_secret"
    t.string "encrypted_otp_secret_iv"
    t.string "encrypted_otp_secret_salt"
    t.integer "consumed_timestep"
    t.boolean "otp_required_for_login", default: false
    t.string "otp_backup_codes", array: true
    t.string "name", null: false
    t.string "role", default: "viewer", null: false
    t.boolean "active", default: true, null: false
    t.string "api_token"
    t.datetime "api_token_created_at"
    t.bigint "created_by_id"
    t.bigint "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string "unconfirmed_email"
    t.boolean "otp_mandatory", default: false, null: false
    t.index ["active"], name: "index_users_on_active"
    t.index ["api_token"], name: "index_users_on_api_token", unique: true
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["created_by_id"], name: "index_users_on_created_by_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["otp_mandatory"], name: "index_users_on_otp_mandatory"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["role"], name: "index_users_on_role"
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
    t.index ["updated_by_id"], name: "index_users_on_updated_by_id"
  end

  add_foreign_key "api_keys", "projects"
  add_foreign_key "classification_requests", "api_keys"
  add_foreign_key "classification_requests", "industries"
  add_foreign_key "classification_requests", "projects"
  add_foreign_key "industry_embeddings", "industries"
  add_foreign_key "project_industries", "industries"
  add_foreign_key "project_industries", "projects"
  add_foreign_key "request_classification_logs", "api_keys"
  add_foreign_key "request_classification_logs", "projects"
  add_foreign_key "users", "users", column: "created_by_id"
  add_foreign_key "users", "users", column: "updated_by_id"
end
