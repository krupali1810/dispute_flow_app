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

ActiveRecord::Schema[7.2].define(version: 2025_12_08_163724) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "adjustments", force: :cascade do |t|
    t.bigint "dispute_id", null: false
    t.bigint "user_id", null: false
    t.integer "amount_cents", null: false
    t.string "currency", default: "USD"
    t.string "reason", null: false
    t.string "adjustment_type", null: false
    t.text "description"
    t.jsonb "metadata", default: {}
    t.datetime "processed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["adjustment_type"], name: "index_adjustments_on_adjustment_type"
    t.index ["dispute_id"], name: "index_adjustments_on_dispute_id"
    t.index ["user_id"], name: "index_adjustments_on_user_id"
  end

  create_table "case_actions", force: :cascade do |t|
    t.bigint "dispute_id", null: false
    t.bigint "user_id"
    t.string "actor", null: false
    t.string "action", null: false
    t.text "note"
    t.jsonb "details", default: {}
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dispute_id"], name: "index_case_actions_on_dispute_id"
    t.index ["user_id"], name: "index_case_actions_on_user_id"
  end

  create_table "charges", force: :cascade do |t|
    t.string "external_id", null: false
    t.integer "amount_cents", null: false
    t.string "currency", default: "USD"
    t.text "description"
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["amount_cents"], name: "index_charges_on_amount_cents"
    t.index ["created_at"], name: "index_charges_on_created_at"
    t.index ["external_id"], name: "index_charges_on_external_id", unique: true
  end

  create_table "disputes", force: :cascade do |t|
    t.bigint "charge_id", null: false
    t.string "external_id", null: false
    t.integer "status", default: 0
    t.integer "amount_cents", null: false
    t.string "currency", default: "USD"
    t.datetime "opened_at", null: false
    t.datetime "closed_at"
    t.text "reason"
    t.jsonb "external_payload", default: {}
    t.string "idempotency_key", null: false
    t.datetime "last_external_update_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["charge_id"], name: "index_disputes_on_charge_id"
    t.index ["external_id"], name: "index_disputes_on_external_id", unique: true
    t.index ["status"], name: "index_disputes_on_status"
  end

  create_table "evidences", force: :cascade do |t|
    t.bigint "dispute_id", null: false
    t.bigint "user_id", null: false
    t.string "kind", null: false
    t.text "content"
    t.string "file_path"
    t.string "file_name"
    t.string "file_content_type"
    t.integer "file_size"
    t.jsonb "metadata", default: {}
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dispute_id"], name: "index_evidences_on_dispute_id"
    t.index ["user_id"], name: "index_evidences_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "password_digest", null: false
    t.integer "role", default: 0
    t.string "time_zone", default: "UTC"
    t.string "first_name"
    t.string "last_name"
    t.boolean "active", default: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_users_on_active"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["role"], name: "index_users_on_role"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "adjustments", "disputes"
  add_foreign_key "adjustments", "users"
  add_foreign_key "case_actions", "disputes"
  add_foreign_key "case_actions", "users"
  add_foreign_key "disputes", "charges"
  add_foreign_key "evidences", "disputes"
  add_foreign_key "evidences", "users"
end
