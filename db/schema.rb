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

ActiveRecord::Schema[7.2].define(version: 2027_01_01_093733) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "access_applications", force: :cascade do |t|
    t.string "name", null: false
    t.string "company_name", null: false
    t.string "subdomain", null: false
    t.string "email", null: false
    t.datetime "email_verified_at"
    t.string "country"
    t.string "phone_number", null: false
    t.string "support_whatsapp"
    t.string "referral_code"
    t.string "status", default: "pending", null: false
    t.string "rejection_reason"
    t.datetime "terms_accepted_at"
    t.datetime "reviewed_at"
    t.bigint "account_id"
    t.string "signup_ip"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_access_applications_on_email"
    t.index ["status"], name: "index_access_applications_on_status"
    t.index ["subdomain"], name: "index_access_applications_on_subdomain"
  end

  create_table "access_point_settings", force: :cascade do |t|
    t.boolean "notification_when_unreachable"
    t.string "unreachable_duration_minutes"
    t.string "notification_phone_number"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "access_points", force: :cascade do |t|
    t.string "name"
    t.string "ping"
    t.string "status"
    t.datetime "checked_at"
    t.integer "account_id"
    t.string "ip"
    t.string "response"
    t.boolean "reachable", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "last_status_changed_at"
    t.datetime "last_notification_sent_at"
    t.string "latitude"
    t.string "longitude"
    t.string "last_status"
    t.string "model"
    t.string "brand"
    t.string "static_ip"
    t.string "mac_address"
    t.string "location"
    t.text "notes"
    t.bigint "nas_router_id"
    t.boolean "hotspot_binding_done", default: false
    t.boolean "snmp_enabled", default: false
    t.string "snmp_community", default: "public"
    t.string "snmp_version", default: "2c"
    t.string "uptime"
    t.integer "signal_strength"
    t.integer "connected_clients", default: 0
    t.datetime "last_seen_at"
    t.string "firmware_version"
    t.float "ping_latency_ms"
    t.string "setup_status", default: "pending"
    t.index ["account_id"], name: "index_access_points_on_account_id"
    t.index ["nas_router_id"], name: "index_access_points_on_nas_router_id"
    t.index ["reachable"], name: "index_access_points_on_reachable"
    t.index ["setup_status"], name: "index_access_points_on_setup_status"
  end

  create_table "accounts", force: :cascade do |t|
    t.string "subdomain"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "domain"
    t.datetime "last_invoiced_at"
    t.datetime "last_billed_at"
    t.string "platform_domain", default: "aitechs.co.ke", null: false
    t.string "referral_code"
    t.bigint "referred_by_account_id"
    t.bigint "referred_by_outside_referrer_id"
    t.datetime "referral_qualified_at"
    t.string "account_type", default: "isp", null: false
    t.string "company_name"
    t.string "status", default: "active", null: false
    t.string "signup_ip"
    t.index ["account_type"], name: "index_accounts_on_account_type"
    t.index ["referral_code"], name: "index_accounts_on_referral_code", unique: true
    t.index ["referred_by_account_id"], name: "index_accounts_on_referred_by_account_id"
    t.index ["referred_by_outside_referrer_id"], name: "index_accounts_on_referred_by_outside_referrer_id"
    t.index ["subdomain"], name: "index_accounts_on_subdomain", unique: true
  end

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

  create_table "activty_logs", force: :cascade do |t|
    t.string "action"
    t.string "subject"
    t.string "description"
    t.string "user"
    t.datetime "date"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.string "ip"
  end

  create_table "ad_events", force: :cascade do |t|
    t.bigint "ad_setting_id", null: false
    t.bigint "account_id", null: false
    t.string "event_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "mac"
    t.index ["account_id", "created_at"], name: "index_ad_events_on_account_id_and_created_at"
    t.index ["account_id"], name: "index_ad_events_on_account_id"
    t.index ["ad_setting_id", "event_type"], name: "index_ad_events_on_ad_setting_id_and_event_type"
    t.index ["ad_setting_id", "mac"], name: "index_ad_events_on_ad_setting_id_and_mac"
    t.index ["ad_setting_id"], name: "index_ad_events_on_ad_setting_id"
  end

  create_table "ad_settings", force: :cascade do |t|
    t.boolean "enabled"
    t.boolean "to_right"
    t.boolean "to_left"
    t.boolean "to_top"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "ad_title"
    t.string "ad_link"
    t.string "position", default: "bottom-right"
    t.integer "ad_duration", default: 15
    t.integer "skip_after", default: 5
    t.boolean "can_skip", default: true
    t.boolean "ad_enabled", default: false
    t.string "media_type"
    t.string "reward_type", default: "specific"
    t.integer "free_minutes", default: 30
    t.string "selected_package"
    t.string "media_url"
    t.string "link_type"
    t.string "design_background"
    t.text "design_config"
    t.integer "tenant_id"
    t.string "design_canvas_w"
    t.string "design_canvas_h"
    t.string "ad_format", default: "image"
    t.integer "impressions_count", default: 0, null: false
    t.integer "clicks_count", default: 0, null: false
  end

  create_table "adguard_clients", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "name", null: false
    t.string "identifier", null: false
    t.string "kind", default: "manual"
    t.bigint "subscriber_id"
    t.boolean "safe_search", default: true
    t.boolean "safe_browsing", default: true
    t.boolean "parental", default: false
    t.boolean "enforced", default: true
    t.jsonb "blocked_services", default: []
    t.string "sync_error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "name"], name: "index_adguard_clients_on_account_id_and_name", unique: true
    t.index ["account_id"], name: "index_adguard_clients_on_account_id"
  end

  create_table "adguard_settings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "nas_router_id"
    t.string "disk", default: "usb1"
    t.string "container_ip", default: "172.18.8.2"
    t.string "gateway_ip", default: "172.18.8.1"
    t.integer "web_port", default: 8082
    t.integer "setup_port", default: 8083
    t.string "username"
    t.string "password"
    t.string "platform_ip"
    t.string "hotspot_cidr"
    t.boolean "installed", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "container_name", default: "AdGuardHome"
    t.integer "container_web_port", default: 80
    t.string "access_mode", default: "nat"
    t.index ["account_id"], name: "index_adguard_settings_on_account_id"
    t.index ["nas_router_id"], name: "index_adguard_settings_on_nas_router_id"
  end

  create_table "admin_settings", force: :cascade do |t|
    t.boolean "enable_2fa_for_admin_sms"
    t.boolean "enable_2fa_for_admin_email"
    t.boolean "send_password_via_sms"
    t.boolean "send_password_via_email"
    t.boolean "check_inactive_days"
    t.boolean "check_inactive_hrs"
    t.boolean "check_inactive_minutes"
    t.boolean "enable_2fa_for_admin_passkeys"
    t.integer "account_id"
    t.integer "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "check_is_inactive", default: false
    t.string "checkinactiveminutes"
    t.string "checkinactivehrs"
    t.string "checkinactivedays"
    t.boolean "enable_2fa_google_auth", default: false
  end

  create_table "admin_web_authn_credentials", force: :cascade do |t|
    t.string "webauthn_id"
    t.string "public_key"
    t.integer "sign_count"
    t.integer "user_id"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "ads", force: :cascade do |t|
    t.string "title"
    t.string "description"
    t.string "business_name"
    t.string "business_type"
    t.string "offer_text"
    t.string "discount"
    t.string "cat_text"
    t.string "background_color"
    t.string "text_color"
    t.string "image"
    t.string "imagePreview"
    t.string "target_url"
    t.boolean "is_active"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "image_preview"
    t.string "phone"
    t.string "email"
    t.string "website"
    t.string "status"
  end

  create_table "analytics_events", force: :cascade do |t|
    t.string "event_type"
    t.string "details"
    t.datetime "timestamp"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "button_name"
    t.bigint "ad_setting_id"
    t.index ["ad_setting_id"], name: "index_analytics_events_on_ad_setting_id"
  end

  create_table "appearance_settings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "color_hsl", default: "173 80% 24%", null: false
    t.string "color_preset_id", default: "teal"
    t.string "font_key", default: "plexMono"
    t.string "display_font_key", default: "plexMono"
    t.boolean "font_italic", default: false
    t.boolean "display_font_italic", default: false
    t.string "radius", default: "balanced"
    t.string "density", default: "comfortable"
    t.string "mode", default: "system"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_appearance_settings_on_account_id", unique: true
  end

  create_table "calendar_events", force: :cascade do |t|
    t.string "event_title"
    t.datetime "start_date_time"
    t.datetime "end_date_time"
    t.string "title"
    t.datetime "start"
    t.datetime "end"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "client"
    t.string "assigned_to"
    t.string "task_type"
    t.string "status"
    t.string "description"
  end

  create_table "calendar_settings", force: :cascade do |t|
    t.string "start_in_hours"
    t.string "start_in_minutes"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "call_center_settings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.boolean "always_open", default: false, null: false
    t.string "open_days", default: "mon,tue,wed,thu,fri", null: false
    t.string "open_from", default: "08:00", null: false
    t.string "open_until", default: "17:00", null: false
    t.string "timezone", default: "Africa/Nairobi", null: false
    t.text "open_message"
    t.text "closed_message"
    t.text "hold_message"
    t.string "hold_music_url"
    t.boolean "record_calls", default: false, null: false
    t.boolean "announce_recording", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "did_numbers"
    t.text "unreachable_message"
    t.index ["account_id"], name: "index_call_center_settings_on_account_id", unique: true
  end

  create_table "cdr", id: false, force: :cascade do |t|
    t.datetime "calldate", precision: nil, null: false
    t.string "clid", limit: 80
    t.string "src", limit: 80
    t.string "dst", limit: 80
    t.string "dcontext", limit: 80
    t.string "channel", limit: 80
    t.string "dstchannel", limit: 80
    t.string "lastapp", limit: 80
    t.string "lastdata", limit: 80
    t.integer "duration"
    t.integer "billsec"
    t.string "disposition", limit: 45
    t.integer "amaflags"
    t.string "accountcode", limit: 20
    t.string "uniqueid", limit: 150
    t.string "userfield", limit: 255
    t.string "peeraccount", limit: 20
    t.string "linkedid", limit: 150
    t.integer "account_id"
    t.string "dialstatus", limit: 20
  end

  create_table "change_logs", force: :cascade do |t|
    t.string "version"
    t.text "system_changes", default: [], array: true
    t.string "change_title"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "client_leads", force: :cascade do |t|
    t.string "name"
    t.string "email"
    t.string "company_name"
    t.string "phone_number"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.string "location"
  end

  create_table "client_mac_adresses", force: :cascade do |t|
    t.string "macadress"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "client_support_tickets", force: :cascade do |t|
    t.string "subject", null: false
    t.text "description", null: false
    t.string "category", default: "system"
    t.string "priority", default: "medium"
    t.string "status", default: "open"
    t.string "raised_by_name"
    t.string "raised_by_email"
    t.string "raised_by_phone"
    t.bigint "account_id", null: false
    t.datetime "resolved_at"
    t.text "admin_notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_client_support_tickets_on_account_id"
    t.index ["priority"], name: "index_client_support_tickets_on_priority"
    t.index ["status"], name: "index_client_support_tickets_on_status"
  end

  create_table "collector_bag_movements", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "collector_customer_id"
    t.bigint "collector_building_id"
    t.string "kind", null: false
    t.integer "quantity", null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_collector_bag_movements_on_account_id"
    t.index ["collector_building_id"], name: "index_collector_bag_movements_on_collector_building_id"
    t.index ["collector_customer_id"], name: "index_collector_bag_movements_on_collector_customer_id"
  end

  create_table "collector_buildings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "name", null: false
    t.string "area", null: false
    t.integer "units"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_collector_buildings_on_account_id"
  end

  create_table "collector_customers", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "collector_building_id", null: false
    t.string "name", null: false
    t.string "phone"
    t.string "unit", null: false
    t.integer "packs_paid", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "account_code"
    t.decimal "credit", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "monthly_fee", precision: 10, scale: 2
    t.index ["account_code"], name: "index_collector_customers_on_account_code", unique: true
    t.index ["account_id"], name: "index_collector_customers_on_account_id"
    t.index ["collector_building_id"], name: "index_collector_customers_on_collector_building_id"
  end

  create_table "collector_invoices", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "collector_customer_id"
    t.bigint "collector_building_id"
    t.string "number", null: false
    t.date "period", null: false
    t.date "issued_on", null: false
    t.date "due_on", null: false
    t.integer "packs", default: 1, null: false
    t.decimal "unit_price", precision: 12, scale: 2, null: false
    t.decimal "total", precision: 12, scale: 2, null: false
    t.string "customer_name"
    t.string "customer_phone"
    t.string "building_name"
    t.string "unit"
    t.string "account_code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "number"], name: "index_collector_invoices_on_account_id_and_number", unique: true
    t.index ["account_id"], name: "index_collector_invoices_on_account_id"
    t.index ["collector_building_id"], name: "index_collector_invoices_on_collector_building_id"
    t.index ["collector_customer_id", "period"], name: "index_collector_invoices_on_collector_customer_id_and_period", unique: true
    t.index ["collector_customer_id"], name: "index_collector_invoices_on_collector_customer_id"
  end

  create_table "collector_manual_entries", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "kind", null: false
    t.string "category"
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.date "entry_date", null: false
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "entry_date"], name: "index_collector_manual_entries_on_account_id_and_entry_date"
    t.index ["account_id"], name: "index_collector_manual_entries_on_account_id"
  end

  create_table "collector_pickups", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "collector_building_id", null: false
    t.date "date", null: false
    t.string "status", default: "pending", null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_collector_pickups_on_account_id"
    t.index ["collector_building_id", "date"], name: "index_collector_pickups_on_collector_building_id_and_date", unique: true
    t.index ["collector_building_id"], name: "index_collector_pickups_on_collector_building_id"
  end

  create_table "collector_schedules", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "collector_building_id", null: false
    t.integer "weekday", null: false
    t.string "start_time"
    t.string "note"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_collector_schedules_on_account_id"
    t.index ["collector_building_id", "weekday"], name: "index_collector_schedules_on_collector_building_id_and_weekday", unique: true
    t.index ["collector_building_id"], name: "index_collector_schedules_on_collector_building_id"
  end

  create_table "collector_transactions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "collector_customer_id"
    t.string "kind", null: false
    t.string "label", null: false
    t.decimal "gross", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "fee", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "net", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "reference"
    t.string "status", default: "completed", null: false
    t.string "source", default: "manual", null: false
    t.string "phone"
    t.integer "packs_added", default: 0, null: false
    t.bigint "collector_building_id"
    t.string "customer_name"
    t.string "building_name"
    t.string "unit"
    t.string "account_code"
    t.string "request_ip"
    t.string "conversation_id"
    t.string "failure_reason"
    t.datetime "completed_at"
    t.index ["account_id", "created_at"], name: "index_collector_transactions_on_account_id_and_created_at"
    t.index ["account_id"], name: "index_collector_transactions_on_account_id"
    t.index ["collector_building_id"], name: "index_collector_transactions_on_collector_building_id"
    t.index ["collector_customer_id"], name: "index_collector_transactions_on_collector_customer_id"
    t.index ["conversation_id"], name: "index_collector_transactions_on_conversation_id", unique: true, where: "(conversation_id IS NOT NULL)"
    t.index ["reference"], name: "index_collector_transactions_on_reference", unique: true
    t.index ["reference"], name: "index_collector_tx_unique_paybill_reference", unique: true, where: "(((kind)::text = 'payment'::text) AND ((source)::text = 'mpesa_paybill'::text) AND (reference IS NOT NULL))"
  end

  create_table "collector_unmatched_payments", force: :cascade do |t|
    t.string "reference", null: false
    t.string "bill_ref"
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "phone"
    t.string "payer_name"
    t.datetime "paid_at"
    t.string "status", default: "unallocated", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["reference"], name: "index_collector_unmatched_payments_on_reference", unique: true
  end

  create_table "company_financial_records", force: :cascade do |t|
    t.string "category"
    t.boolean "is_intercompany"
    t.string "amount"
    t.string "description"
    t.string "transaction_type"
    t.string "company"
    t.datetime "date"
    t.string "counterparty"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "reference"
  end

  create_table "company_ids", force: :cascade do |t|
    t.string "company_id"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "company_leads", force: :cascade do |t|
    t.string "name"
    t.string "company_name"
    t.string "email"
    t.string "message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "phone_number"
    t.string "status", default: "new", null: false
    t.string "source", default: "manual"
    t.index ["source"], name: "index_company_leads_on_source"
    t.index ["status"], name: "index_company_leads_on_status"
  end

  create_table "company_settings", force: :cascade do |t|
    t.string "company_name"
    t.string "email_info"
    t.string "contact_info"
    t.string "agent_email"
    t.string "customer_support_phone_number"
    t.string "customer_support_email"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.string "logo"
    t.string "location"
  end

  create_table "customer_portals", force: :cascade do |t|
    t.string "username"
    t.string "password"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "default_system_ad_settings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "ad_id", null: false
    t.boolean "enabled", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "ad_id"], name: "index_default_system_ad_settings_on_account_id_and_ad_id", unique: true
    t.index ["account_id"], name: "index_default_system_ad_settings_on_account_id"
  end

  create_table "dial_mpesa_settings", force: :cascade do |t|
    t.integer "account_id"
    t.string "account_type"
    t.string "short_code"
    t.string "consumer_key"
    t.string "consumer_secret"
    t.string "passkey"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "dial_up_mpesa_settings", force: :cascade do |t|
    t.string "account_type"
    t.string "short_code"
    t.string "consumer_key"
    t.string "consumer_secret"
    t.string "passkey"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "drawings", force: :cascade do |t|
    t.string "drawing_type"
    t.json "position"
    t.json "path"
    t.json "paths"
    t.json "center"
    t.json "bounds"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "title"
  end

  create_table "email_settings", force: :cascade do |t|
    t.string "smtp_host"
    t.string "smtp_username"
    t.string "sender_email"
    t.string "smtp_password"
    t.string "api_key"
    t.string "domain"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.string "smtp_port"
  end

  create_table "email_verification_codes", force: :cascade do |t|
    t.string "email", null: false
    t.string "code_digest", null: false
    t.integer "attempts", default: 0, null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_email_verification_codes_on_email"
  end

  create_table "equipment", force: :cascade do |t|
    t.string "user"
    t.string "name"
    t.string "model"
    t.string "serial_number"
    t.string "price"
    t.string "amount_paid"
    t.string "account_number"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.string "device_type"
    t.string "name_of_customer"
  end

  create_table "free_trial_devices", force: :cascade do |t|
    t.string "mac_address"
    t.integer "account_id"
    t.string "package"
    t.datetime "used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "general_settings", force: :cascade do |t|
    t.string "title"
    t.string "timezone"
    t.string "allowed_ips", default: [], array: true
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "google_maps", force: :cascade do |t|
    t.string "api_key"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "grace_period_settings", force: :cascade do |t|
    t.integer "grace_period_value", default: 1, null: false
    t.string "grace_period_unit", default: "days", null: false
    t.boolean "enabled", default: true, null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "sla_threshold_hours", default: 24, null: false
    t.index ["account_id"], name: "index_grace_period_settings_on_account_id"
  end

  create_table "hotspot_and_dial_plans", force: :cascade do |t|
    t.datetime "expiry"
    t.string "status"
    t.integer "expiry_days"
    t.string "company_name"
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
  end

  create_table "hotspot_app_notifications", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "title", null: false
    t.text "body", null: false
    t.string "kind", default: "broadcast", null: false
    t.string "sent_by"
    t.integer "sent_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "sent_at"
    t.integer "device_count", default: 0, null: false
    t.index ["account_id", "created_at"], name: "index_hotspot_app_notifications_on_account_id_and_created_at"
    t.index ["account_id"], name: "index_hotspot_app_notifications_on_account_id"
  end

  create_table "hotspot_app_sessions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "phone", null: false
    t.string "device_id", null: false
    t.string "token_digest", null: false
    t.string "fcm_token"
    t.string "platform"
    t.datetime "last_seen_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "phone"], name: "index_hotspot_app_sessions_on_account_id_and_phone"
    t.index ["account_id"], name: "index_hotspot_app_sessions_on_account_id"
    t.index ["fcm_token"], name: "index_hotspot_app_sessions_on_fcm_token"
    t.index ["token_digest"], name: "index_hotspot_app_sessions_on_token_digest", unique: true
  end

  create_table "hotspot_blocked_numbers", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "phone_number", null: false
    t.string "reason"
    t.string "blocked_by"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "phone_number"], name: "index_hotspot_blocked_numbers_on_account_id_and_phone_number", unique: true
    t.index ["account_id"], name: "index_hotspot_blocked_numbers_on_account_id"
  end

  create_table "hotspot_bypass_settings", force: :cascade do |t|
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "max_tv_plan_replacements", default: 1, null: false
    t.boolean "tv_plan_replacement_requires_unlock", default: true, null: false
  end

  create_table "hotspot_customizations", force: :cascade do |t|
    t.boolean "customize_template_and_package_per_location"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "enable_autologin"
    t.boolean "enable_compensation"
    t.string "compensation_minutes"
    t.string "compensation_hours"
    t.integer "max_customer_bypass_devices", default: 1
    t.boolean "allow_device_self_service", default: false
  end

  create_table "hotspot_loyalty_activities", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "hotspot_loyalty_point_id", null: false
    t.string "kind", null: false
    t.integer "points", null: false
    t.integer "balance_after", null: false
    t.decimal "amount", precision: 12, scale: 2
    t.string "package"
    t.string "reference"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "reference", "kind"], name: "idx_on_account_id_reference_kind_3c93240279"
    t.index ["account_id"], name: "index_hotspot_loyalty_activities_on_account_id"
    t.index ["hotspot_loyalty_point_id"], name: "index_hotspot_loyalty_activities_on_hotspot_loyalty_point_id"
  end

  create_table "hotspot_loyalty_points", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "phone", null: false
    t.string "name"
    t.integer "balance", default: 0, null: false
    t.integer "lifetime_earned", default: 0, null: false
    t.integer "lifetime_spent", default: 0, null: false
    t.decimal "total_spent_amount", precision: 12, scale: 2, default: "0.0"
    t.integer "purchase_count", default: 0
    t.string "last_package"
    t.datetime "last_purchase_at"
    t.datetime "first_seen_at"
    t.datetime "last_claim_at"
    t.boolean "expiry_warning_sent", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "phone"], name: "index_hotspot_loyalty_points_on_account_id_and_phone", unique: true
    t.index ["account_id"], name: "index_hotspot_loyalty_points_on_account_id"
  end

  create_table "hotspot_loyalty_settings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.boolean "enabled", default: false, null: false
    t.decimal "earn_rate_percent", precision: 5, scale: 2, default: "5.0"
    t.integer "max_points"
    t.integer "expire_after_days", default: 30
    t.integer "expire_warning_days", default: 2
    t.integer "expire_min_balance", default: 10
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_hotspot_loyalty_settings_on_account_id", unique: true
  end

  create_table "hotspot_mpesa_revenues", force: :cascade do |t|
    t.string "voucher"
    t.string "payment_method"
    t.string "reference"
    t.string "time_paid"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "amount"
    t.string "name"
    t.integer "hotspot_voucher_id"
    t.string "login_by"
    t.string "phone_number"
    t.boolean "paid_out", default: false
    t.datetime "paid_out_at"
    t.integer "amount_disbursed"
    t.string "status"
    t.string "checkout_request_id"
    t.string "payment_type", default: "voucher", null: false
    t.bigint "tv_plan_id"
    t.string "device_name"
    t.index ["created_at"], name: "index_hotspot_mpesa_revenues_on_created_at"
  end

  create_table "hotspot_mpesa_settings", force: :cascade do |t|
    t.string "account_type"
    t.string "short_code"
    t.string "consumer_key"
    t.string "consumer_secret"
    t.string "passkey"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "api_initiator_password"
    t.string "api_initiator_username"
    t.string "phone_number"
    t.integer "tenant_id"
    t.boolean "no_api_keys", default: false
  end

  create_table "hotspot_packages", force: :cascade do |t|
    t.string "name"
    t.string "price"
    t.string "download_limit"
    t.string "upload_limit"
    t.integer "account_id"
    t.string "tx_rate_limit"
    t.string "rx_rate_limit"
    t.string "validity_period_units"
    t.string "download_burst_limit"
    t.integer "validity"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "profile_id"
    t.string "limitation_id"
    t.string "profile_limitation_id"
    t.string "upload_burst_limit"
    t.string "user_profile_id"
    t.datetime "valid_from"
    t.datetime "valid_until"
    t.string "weekdays", default: [], array: true
    t.string "shared_users", default: "1"
    t.string "location"
    t.string "package_speed"
    t.boolean "burst_enabled", default: false
    t.string "burst_limit_download"
    t.string "burst_limit_upload"
    t.string "burst_threshold_download"
    t.string "burst_threshold_upload"
    t.integer "burst_time"
    t.boolean "enable_free_trial"
    t.string "free_trial_download_limit"
    t.string "free_trial_upload_limit"
    t.string "free_trial_duration_minutes"
    t.string "intended_device_type"
    t.string "device_icon"
    t.string "nas_router"
    t.string "sync_status", default: "not_synced"
    t.datetime "synced_at"
    t.string "sync_error"
    t.boolean "enabled", default: true, null: false
    t.bigint "data_limit_bytes"
    t.integer "idle_timeout_value"
    t.string "idle_timeout_unit"
    t.integer "idle_timeout_seconds"
    t.boolean "loyalty_redeemable", default: false, null: false
    t.integer "loyalty_points_cost"
    t.string "mikrotik_profile_name"
    t.boolean "securenet", default: false, null: false
    t.index ["enabled"], name: "index_hotspot_packages_on_enabled"
    t.index ["name"], name: "index_hotspot_packages_on_name"
  end

  create_table "hotspot_plans", force: :cascade do |t|
    t.string "name", default: "Free Trial"
    t.string "hotspot_subscribers", default: "unlimited"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.string "billing_cycle"
    t.string "status", default: "active"
    t.boolean "condition"
    t.datetime "expiry"
    t.string "price", default: "0"
    t.integer "expiry_days", default: 3
    t.datetime "last_invoiced_at"
    t.string "plan_name"
    t.string "company_name"
    t.string "description", default: "4% of hotspot revenue"
  end

  create_table "hotspot_portal_otps", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "phone", null: false
    t.string "code_digest", null: false
    t.datetime "expires_at", null: false
    t.integer "attempts", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "phone"], name: "index_hotspot_portal_otps_on_account_id_and_phone"
  end

  create_table "hotspot_settings", force: :cascade do |t|
    t.string "phone_number"
    t.string "hotspot_name"
    t.string "hotspot_info"
    t.string "hotspot_banner"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "email"
    t.string "voucher_type", default: "Mixed"
    t.string "voucher_expiration"
    t.boolean "has_api_key"
    t.string "code_length"
    t.string "voucher_prefix"
    t.jsonb "page_design", default: {}, null: false
    t.datetime "page_design_published_at"
    t.text "broadcast_message"
    t.boolean "broadcast_enabled", default: false, null: false
    t.string "broadcast_level", default: "warning", null: false
    t.datetime "broadcast_updated_at"
    t.index ["account_id"], name: "index_hotspot_settings_on_account_id"
    t.index ["page_design"], name: "index_hotspot_settings_on_page_design", using: :gin
  end

  create_table "hotspot_sms_templates", force: :cascade do |t|
    t.string "category", null: false
    t.string "title", null: false
    t.text "message", default: "", null: false
    t.boolean "active", default: false, null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "category"], name: "index_hotspot_sms_templates_on_account_and_category", unique: true
  end

  create_table "hotspot_subscriptions", force: :cascade do |t|
    t.string "voucher"
    t.string "ip_address"
    t.string "start_time"
    t.string "up_time"
    t.string "download"
    t.string "upload"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "hotspot_templates", force: :cascade do |t|
    t.string "name"
    t.integer "account_id"
    t.string "preview_image"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "sleekspot", default: false
    t.boolean "attractive", default: false
    t.boolean "clean", default: false
    t.boolean "default", default: false
    t.boolean "flat", default: false
    t.boolean "minimal", default: false
    t.boolean "simple", default: false
    t.boolean "default_template", default: false
    t.boolean "pepea"
    t.boolean "premium"
    t.string "location"
    t.index ["account_id"], name: "index_hotspot_templates_on_account_id"
  end

  create_table "hotspot_vouchers", force: :cascade do |t|
    t.string "voucher"
    t.string "status"
    t.datetime "expiration"
    t.string "speed_limit"
    t.string "phone"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.string "package"
    t.string "user_manager_user_id"
    t.string "user_profile_id"
    t.string "shared_users"
    t.datetime "sms_sent_at"
    t.datetime "sms_sent_at_voucher"
    t.datetime "last_logged_in"
    t.string "mac"
    t.string "ip"
    t.boolean "sms_sent", default: false
    t.datetime "time_paid"
    t.string "payment_method"
    t.string "reference"
    t.string "amount"
    t.string "customer"
    t.boolean "used_voucher", default: false
    t.string "checkout_request_id"
    t.string "payment_status"
    t.string "merchant_request_id"
    t.integer "hotspot_package_id"
    t.string "voucher_expiration"
    t.boolean "is_online"
    t.string "login_by"
    t.boolean "sent_sms_compensation", default: false
    t.string "sync_status", default: "not_synced"
    t.datetime "synced_at"
    t.string "sync_error"
    t.string "nas_router"
    t.index ["account_id"], name: "index_hotspot_vouchers_on_account_id"
    t.index ["voucher"], name: "index_hotspot_vouchers_on_voucher", unique: true
  end

  create_table "incidents", force: :cascade do |t|
    t.string "title", null: false
    t.string "incident_type", default: "outage", null: false
    t.string "status", default: "ongoing", null: false
    t.datetime "start_time", null: false
    t.datetime "end_time"
    t.text "notes"
    t.string "router_scope", default: "all", null: false
    t.json "affected_routers", default: []
    t.string "service_type", default: "hotspot", null: false
    t.boolean "compensate", default: false, null: false
    t.boolean "active_customers_only", default: false, null: false
    t.datetime "compensated_at"
    t.integer "compensated_count", default: 0
    t.integer "sms_sent_count", default: 0
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "expired_lookback_days", default: 3, null: false
    t.index ["account_id", "start_time"], name: "index_incidents_on_account_id_and_start_time"
    t.index ["account_id"], name: "index_incidents_on_account_id"
  end

  create_table "invoice_payments", force: :cascade do |t|
    t.string "reference"
    t.string "phone_number"
    t.string "payer_name"
    t.decimal "amount", precision: 12, scale: 2
    t.datetime "paid_at"
    t.string "status", default: "completed"
    t.bigint "invoice_id"
    t.bigint "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_invoice_payments_on_account_id"
    t.index ["invoice_id"], name: "index_invoice_payments_on_invoice_id"
    t.index ["reference"], name: "index_invoice_payments_on_reference", unique: true
  end

  create_table "invoices", force: :cascade do |t|
    t.string "invoice_number"
    t.datetime "invoice_date"
    t.datetime "due_date"
    t.string "total"
    t.string "status"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "invoice_desciption"
    t.string "plan_name"
    t.datetime "last_invoiced_at"
    t.integer "amount_paid"
    t.decimal "credit_applied", precision: 10, scale: 2, default: "0.0"
  end

  create_table "ip_bindings", force: :cascade do |t|
    t.string "router"
    t.string "name"
    t.string "package"
    t.string "mac"
    t.string "ip"
    t.string "device_type"
    t.integer "account_id"
    t.integer "router_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "expiry"
    t.bigint "tv_plan_id"
    t.string "phone"
    t.string "source", default: "manual"
    t.string "status", default: "active"
    t.boolean "replacement_allowed", default: false
    t.string "account_number_source"
    t.integer "replacement_count", default: 0, null: false
    t.index ["tv_plan_id"], name: "index_ip_bindings_on_tv_plan_id"
  end

  create_table "ip_networks", force: :cascade do |t|
    t.string "network"
    t.string "title"
    t.string "ip_adress"
    t.string "subnet_mask"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "total_ip_addresses"
    t.string "net_mask"
    t.string "client_host_range"
    t.string "nas"
  end

  create_table "ip_pools", force: :cascade do |t|
    t.string "name", null: false
    t.bigint "nas_router_id", null: false
    t.bigint "account_id", null: false
    t.string "ip_range_start", null: false
    t.string "ip_range_end", null: false
    t.string "subnet_mask"
    t.string "gateway"
    t.string "primary_dns"
    t.string "secondary_dns"
    t.text "description"
    t.string "status", default: "active", null: false
    t.boolean "synced", default: false, null: false
    t.datetime "last_synced_at"
    t.string "mikrotik_pool_id"
    t.integer "used_ips", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "name"], name: "index_ip_pools_on_account_id_and_name", unique: true
    t.index ["account_id"], name: "index_ip_pools_on_account_id"
    t.index ["nas_router_id"], name: "index_ip_pools_on_nas_router_id"
  end

  create_table "isp_subscriptions", force: :cascade do |t|
    t.integer "account_id"
    t.datetime "next_billing_date"
    t.string "payment_status"
    t.string "currency", default: "KES"
    t.string "plan_name"
    t.string "features", default: [], array: true
    t.string "renewal_period", default: "monthly"
    t.datetime "last_payment_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "license_settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "phone_number"
    t.integer "account_id"
    t.boolean "phone_notification"
    t.integer "expiry_warning_days"
  end

  create_table "limit_payments", force: :cascade do |t|
    t.string "id_number", null: false
    t.string "phone", null: false
    t.integer "new_limit", null: false
    t.integer "amount", null: false
    t.string "external_reference", null: false
    t.string "payhero_reference"
    t.string "checkout_request_id"
    t.string "mpesa_receipt"
    t.string "status", default: "pending", null: false
    t.string "result_desc"
    t.json "callback_payload"
    t.datetime "paid_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["external_reference"], name: "index_limit_payments_on_external_reference", unique: true
    t.index ["id_number"], name: "index_limit_payments_on_id_number"
    t.index ["status"], name: "index_limit_payments_on_status"
  end

  create_table "maintenance_settings", force: :cascade do |t|
    t.boolean "enabled"
    t.datetime "until_time"
    t.text "message"
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_maintenance_settings_on_account_id"
  end

  create_table "market_buyers", force: :cascade do |t|
    t.string "company_name", null: false
    t.string "contact_name"
    t.string "email", null: false
    t.string "phone_number", null: false
    t.string "password_digest", null: false
    t.string "buyer_type", default: "recycler", null: false
    t.string "status", default: "pending", null: false
    t.text "verification_notes"
    t.datetime "verified_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "free_trial_used_at"
    t.index ["email"], name: "index_market_buyers_on_email", unique: true
  end

  create_table "market_events", force: :cascade do |t|
    t.bigint "market_listing_id", null: false
    t.bigint "account_id"
    t.string "kind", null: false
    t.date "day", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["market_listing_id", "account_id", "kind", "day"], name: "idx_market_events_dedupe"
    t.index ["market_listing_id"], name: "index_market_events_on_market_listing_id"
  end

  create_table "market_listings", force: :cascade do |t|
    t.bigint "market_buyer_id", null: false
    t.string "title", null: false
    t.string "material", null: false
    t.text "description"
    t.decimal "price", precision: 10, scale: 2
    t.string "unit", default: "kg", null: false
    t.string "areas"
    t.string "contact_phone", null: false
    t.string "whatsapp_phone"
    t.string "logo_url"
    t.string "plan", default: "standard", null: false
    t.string "status", default: "awaiting_payment", null: false
    t.decimal "amount_due", precision: 10, scale: 2, default: "0.0", null: false
    t.datetime "paid_at"
    t.string "payment_reference"
    t.string "rejection_reason"
    t.integer "views_count", default: 0, null: false
    t.integer "contacts_count", default: 0, null: false
    t.integer "reports_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "starts_at"
    t.datetime "ends_at"
    t.datetime "approved_at"
    t.string "billing", default: "daily", null: false
    t.integer "days", default: 7, null: false
    t.boolean "trial_requested", default: false, null: false
    t.index ["market_buyer_id"], name: "index_market_listings_on_market_buyer_id"
    t.index ["status", "starts_at", "ends_at"], name: "index_market_listings_on_status_and_starts_at_and_ends_at"
  end

  create_table "market_payments", force: :cascade do |t|
    t.bigint "market_listing_id", null: false
    t.bigint "market_buyer_id", null: false
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.string "billing", null: false
    t.integer "days", null: false
    t.string "phone"
    t.string "status", default: "pending", null: false
    t.string "source", default: "mpesa", null: false
    t.string "checkout_request_id"
    t.string "merchant_request_id"
    t.string "mpesa_receipt"
    t.string "result_desc"
    t.datetime "paid_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["checkout_request_id"], name: "index_market_payments_on_checkout_request_id", unique: true
    t.index ["market_buyer_id"], name: "index_market_payments_on_market_buyer_id"
    t.index ["market_listing_id"], name: "index_market_payments_on_market_listing_id"
  end

  create_table "nas", force: :cascade do |t|
    t.string "name"
    t.string "shortname"
    t.string "ipaddr"
    t.string "secret"
    t.string "nas_type"
    t.integer "ports"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
  end

  create_table "nas_routers", force: :cascade do |t|
    t.string "name"
    t.string "ip_address"
    t.string "username"
    t.string "password"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "location"
    t.string "last_status"
    t.datetime "last_status_changed_at"
    t.datetime "last_notification_sent_at"
    t.string "api_username"
    t.string "api_password"
    t.string "router_id"
    t.string "router_ip"
    t.integer "winbox_relay_port"
    t.datetime "winbox_relay_expires_at"
    t.string "html_directory"
    t.jsonb "published_page_design"
    t.datetime "page_published_at"
    t.index ["account_id", "last_status"], name: "index_nas_routers_on_account_id_and_last_status"
    t.index ["account_id"], name: "index_nas_routers_on_account_id"
    t.index ["last_notification_sent_at"], name: "index_nas_routers_on_last_notification_sent_at"
    t.index ["last_status"], name: "index_nas_routers_on_last_status"
    t.index ["last_status_changed_at"], name: "index_nas_routers_on_last_status_changed_at"
    t.index ["winbox_relay_port"], name: "index_nas_routers_on_winbox_relay_port", unique: true
  end

  create_table "nas_settings", force: :cascade do |t|
    t.boolean "notification_when_unreachable"
    t.string "notification_phone_number"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.integer "unreachable_duration_minutes"
    t.boolean "use_radius", default: false, null: false
    t.index ["account_id"], name: "index_nas_settings_on_account_id"
    t.index ["notification_when_unreachable"], name: "index_nas_settings_on_notification_when_unreachable"
  end

  create_table "network_connections", force: :cascade do |t|
    t.string "source_kind"
    t.bigint "source_id"
    t.string "target_kind"
    t.bigint "target_id"
    t.string "category"
    t.string "cable_type"
    t.string "label"
    t.integer "bandwidth_mbps"
    t.integer "distance_m"
    t.string "status"
    t.json "path"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "source_type"
    t.string "target_type"
    t.index ["account_id"], name: "index_network_connections_on_account_id"
    t.index ["source_type", "source_id"], name: "index_network_connections_on_source"
    t.index ["target_type", "target_id"], name: "index_network_connections_on_target"
  end

  create_table "network_devices", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "account_id"
    t.bigint "pop_id"
    t.string "device_type"
    t.string "name"
    t.string "identifier"
    t.float "lat"
    t.float "lng"
    t.string "address"
    t.bigint "router_id"
    t.string "status", default: "unknown"
    t.text "description"
    t.string "source", default: "manual"
    t.jsonb "metadata", default: {}
    t.index ["account_id"], name: "index_network_devices_on_account_id"
    t.index ["pop_id"], name: "index_network_devices_on_pop_id"
    t.index ["router_id"], name: "index_network_devices_on_router_id"
  end

  create_table "nodes", force: :cascade do |t|
    t.string "name"
    t.string "latitude"
    t.string "longitude"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "country"
    t.integer "account_id"
  end

  create_table "onus", force: :cascade do |t|
    t.string "serial_number"
    t.string "oui"
    t.string "product_class"
    t.string "manufacturer"
    t.string "onu_id"
    t.string "status"
    t.string "last_inform"
    t.integer "account_id"
    t.string "last_boot"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "ssid1"
    t.string "ssid2"
    t.string "wan_ip"
    t.string "mac_adress"
    t.string "software_version"
    t.string "hardware_version"
    t.string "uptime"
    t.string "cpu_used"
    t.string "ram_used"
    t.string "dhcp_name"
    t.string "dhcp_addressing_type"
    t.string "dhcp_connection_status"
    t.string "dhcp_uptime"
    t.string "dhcp_ip"
    t.string "dhcp_subnet_mask"
    t.string "dhcp_gateway"
    t.string "dhcp_dns_servers"
    t.string "dhcp_last_connection_error"
    t.string "dhcp_max_mtu_size"
    t.string "dhcp_nat_enabled"
    t.string "dhcp_vlan_id"
    t.string "dhcp_mac_address"
    t.string "wifi_password1"
    t.string "wifi_password2"
    t.string "wlan1_status"
    t.boolean "enable1"
    t.string "rf_band1"
    t.boolean "radio_enabled1"
    t.string "total_associations1"
    t.boolean "ssid_advertisment_enabled1"
    t.string "wpa_encryption1"
    t.string "channel_width1"
    t.boolean "autochannel1"
    t.string "channel"
    t.string "country_regulatory_domain1"
    t.string "tx_power1"
    t.string "authentication_mode1"
    t.string "standard1"
    t.string "lan_ip_interface_address"
    t.string "lan_ip_interface_net_mask"
    t.boolean "dhcp_server_enable"
    t.string "dhcp_ip_pool_min_addr"
    t.string "dhcp_ip_pool_max_addr"
    t.string "dhcp_server_subnet_mask"
    t.string "dhcp_server_default_gateway"
    t.string "dhcp_server_dns_servers"
    t.string "lease_time"
    t.string "clients_domain_name"
    t.string "reserved_ip_address"
    t.string "location"
  end

  create_table "outside_referrers", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "phone_number", null: false
    t.string "password_digest", null: false
    t.string "referral_code", null: false
    t.string "status", default: "active"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_outside_referrers_on_email", unique: true
    t.index ["phone_number"], name: "index_outside_referrers_on_phone_number", unique: true
    t.index ["referral_code"], name: "index_outside_referrers_on_referral_code", unique: true
  end

  create_table "p_poe_packages", id: false, force: :cascade do |t|
    t.string "name"
    t.string "price"
    t.string "download_limit"
    t.string "upload_limit"
    t.string "tx_rate_limit"
    t.string "rx_rate_limit"
    t.string "validity_period_units"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.string "download_burst_limit"
    t.string "upload_burst_limit"
    t.string "mikrotik_id"
    t.integer "id"
    t.integer "validity"
  end

  create_table "package_routers", force: :cascade do |t|
    t.bigint "package_id", null: false
    t.bigint "nas_router_id", null: false
    t.bigint "ip_pool_id", null: false
    t.string "mikrotik_ppp_profile_id"
    t.boolean "synced", default: false
    t.boolean "is_default", default: false
    t.datetime "last_synced_at"
    t.string "sync_error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ip_pool_id"], name: "index_package_routers_on_ip_pool_id"
    t.index ["nas_router_id"], name: "index_package_routers_on_nas_router_id"
    t.index ["package_id", "nas_router_id"], name: "index_package_routers_on_package_id_and_nas_router_id", unique: true
    t.index ["package_id"], name: "index_package_routers_on_package_id"
  end

  create_table "packages", force: :cascade do |t|
    t.string "name"
    t.integer "price"
    t.string "download_limit"
    t.string "upload_limit"
    t.integer "account_id"
    t.string "tx_rate_limit"
    t.string "rx_rate_limit"
    t.string "validity_period_units"
    t.string "download_burst_limit"
    t.string "upload_burst_limit"
    t.integer "validity"
    t.string "mikrotik_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "limitation_id"
    t.string "profile_limitation_id"
    t.string "router_name"
    t.string "ip_pool"
    t.string "ppoe_profile_id"
    t.string "package"
    t.string "wifi_package"
    t.string "daily_charge"
    t.string "burst_upload_speedburst_download_speed"
    t.string "burst_threshold_download"
    t.string "burst_threshold_upload"
    t.string "burst_time"
    t.string "burst_upload_speed"
    t.string "burst_download_speed"
    t.string "aggregation"
    t.string "subscription"
    t.boolean "fup_enabled", default: false
    t.string "fup_data_unit"
    t.integer "fup_data_limit"
    t.string "nas_router"
    t.string "plan_type", default: "standard", null: false
    t.string "router_profile_name"
    t.boolean "public", default: true
    t.bigint "fup_throttle_plan_id"
    t.boolean "synced", default: false
    t.datetime "last_synced_at"
    t.string "description"
    t.string "status", default: "active"
    t.string "sync_error"
  end

  create_table "partners", force: :cascade do |t|
    t.string "full_name"
    t.string "partner_type"
    t.string "status"
    t.string "email"
    t.string "phone"
    t.string "city"
    t.string "country"
    t.string "notes"
    t.string "commission_type"
    t.integer "commission_rate"
    t.integer "fixed_amount"
    t.integer "minimum_payout"
    t.string "payout_method"
    t.string "payout_frequency"
    t.string "mpesa_number"
    t.string "mpesa_name"
    t.string "bank_name"
    t.string "account_number"
    t.string "account_name"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "payhero_channels", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "channel_type", null: false
    t.string "short_code", null: false
    t.string "account_number"
    t.string "description", null: false
    t.bigint "payhero_channel_id", null: false
    t.boolean "is_default", default: false, null: false
    t.boolean "is_active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "is_default"], name: "index_payhero_channels_on_account_id_and_is_default"
    t.index ["account_id"], name: "index_payhero_channels_on_account_id"
    t.index ["payhero_channel_id"], name: "index_payhero_channels_on_payhero_channel_id", unique: true
  end

  create_table "payment_gateway_otps", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "account_id", null: false
    t.string "code_digest", null: false
    t.string "channel", null: false
    t.integer "attempts", default: 0, null: false
    t.datetime "expires_at", null: false
    t.datetime "consumed_at"
    t.string "request_ip"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_payment_gateway_otps_on_account_id"
    t.index ["user_id", "consumed_at"], name: "index_payment_gateway_otps_on_user_id_and_consumed_at"
    t.index ["user_id", "created_at"], name: "index_payment_gateway_otps_on_user_id_and_created_at"
    t.index ["user_id"], name: "index_payment_gateway_otps_on_user_id"
  end

  create_table "payment_gateway_pin_settings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "pin_digest"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "locked_until"
    t.index ["account_id"], name: "index_payment_gateway_pin_settings_on_account_id", unique: true
  end

  create_table "payment_gateway_settings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "use_case", null: false
    t.string "gateway", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "use_case"], name: "index_payment_gateway_settings_on_account_id_and_use_case", unique: true
    t.index ["account_id"], name: "index_payment_gateway_settings_on_account_id"
  end

  create_table "paystack_settings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "public_key"
    t.string "secret_key"
    t.boolean "enabled", default: false, null: false
    t.boolean "use_for_hotspot", default: false, null: false
    t.boolean "use_for_tv_plans", default: false, null: false
    t.jsonb "ip_whitelist", default: []
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_paystack_settings_on_account_id", unique: true
  end

  create_table "platform_bulk_sms_settings", force: :cascade do |t|
    t.string "api_key"
    t.string "partner_id"
    t.string "shortcode"
    t.decimal "cost_price_per_sms", precision: 8, scale: 4, default: "0.3"
    t.decimal "sell_price_per_sms", precision: 8, scale: 4, default: "0.6"
    t.boolean "enabled", default: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "pops", force: :cascade do |t|
    t.string "name"
    t.decimal "lat", precision: 10, scale: 6
    t.decimal "lng", precision: 10, scale: 6
    t.string "address"
    t.string "status"
    t.integer "account_id"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "router"
    t.bigint "router_id"
    t.index ["account_id"], name: "index_pops_on_account_id"
    t.index ["router_id"], name: "index_pops_on_router_id"
  end

  create_table "pp_poe_mpesa_revenues", force: :cascade do |t|
    t.string "payment_method"
    t.string "reference"
    t.datetime "time_paid"
    t.integer "account_id"
    t.string "account_number"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "amount"
    t.string "customer_name"
    t.string "payment_type", default: "deposit"
    t.integer "subscriber_id"
    t.datetime "paid_out_at"
    t.boolean "paid_out", default: false
    t.integer "amount_disbursed"
    t.string "status"
  end

  create_table "pp_poe_plans", force: :cascade do |t|
    t.string "maximum_pppoe_subscribers", default: "unlimited"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name", default: "Free Trial"
    t.datetime "expiry"
    t.integer "account_id"
    t.string "billing_cycle"
    t.string "status", default: "active"
    t.boolean "condition"
    t.string "price", default: "0"
    t.integer "expiry_days", default: 3
    t.datetime "last_invoiced_at"
    t.string "plan_name"
    t.string "company_name"
    t.string "description", default: "25 ksh per customer"
  end

  create_table "prefix_and_digits", force: :cascade do |t|
    t.string "prefix"
    t.integer "minimum_digits"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.integer "user_id"
  end

  create_table "promotional_plans", force: :cascade do |t|
    t.bigint "hotspot_package_id", null: false
    t.string "name", null: false
    t.string "badge_text"
    t.text "description"
    t.datetime "start_date", null: false
    t.datetime "end_date", null: false
    t.string "recurrence_type", default: "one_time", null: false
    t.time "daily_start_time"
    t.time "daily_end_time"
    t.integer "account_id"
    t.string "discount_type", default: "percentage", null: false
    t.decimal "discount_value", precision: 10, scale: 2, null: false
    t.integer "max_redemptions"
    t.integer "current_redemptions", default: 0, null: false
    t.integer "display_priority", default: 0, null: false
    t.boolean "show_countdown_timer", default: true, null: false
    t.boolean "show_stock_indicator", default: true, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "active"], name: "index_promotional_plans_on_account_id_and_active"
    t.index ["hotspot_package_id"], name: "index_promotional_plans_on_hotspot_package_id"
    t.index ["start_date", "end_date"], name: "index_promotional_plans_on_start_date_and_end_date"
  end

  create_table "referral_earnings", force: :cascade do |t|
    t.string "referrer_type", null: false
    t.bigint "referrer_id", null: false
    t.bigint "referred_account_id", null: false
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.string "status", default: "pending", null: false
    t.string "reason"
    t.boolean "paid_out", default: false
    t.datetime "available_at"
    t.datetime "paid_out_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "applied_to_invoice_id"
    t.datetime "applied_at"
    t.index ["applied_to_invoice_id"], name: "index_referral_earnings_on_applied_to_invoice_id"
    t.index ["referred_account_id"], name: "index_referral_earnings_on_referred_account_id"
    t.index ["referrer_type", "referrer_id"], name: "index_referral_earnings_on_referrer"
    t.index ["status"], name: "index_referral_earnings_on_status"
  end

  create_table "referral_withdrawals", force: :cascade do |t|
    t.string "referrer_type", null: false
    t.bigint "referrer_id", null: false
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.string "phone_number", null: false
    t.string "status", default: "pending", null: false
    t.string "idempotency_key", null: false
    t.string "error_message"
    t.datetime "paid_out_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["idempotency_key"], name: "index_referral_withdrawals_on_idempotency_key", unique: true
    t.index ["referrer_type", "referrer_id"], name: "index_referral_withdrawals_on_referrer"
  end

  create_table "router_daily_usages", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "router_name", null: false
    t.date "day", null: false
    t.bigint "bytes", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "router_name", "day"], name: "idx_router_daily_usage_unique", unique: true
  end

  create_table "router_settings", force: :cascade do |t|
    t.string "router_name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.boolean "use_radius", default: false
  end

  create_table "router_status_logs", force: :cascade do |t|
    t.bigint "nas_router_id", null: false
    t.bigint "tenant_id", null: false
    t.string "ip", null: false
    t.boolean "reachable", null: false
    t.text "response"
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["nas_router_id", "occurred_at"], name: "index_router_status_logs_on_nas_router_id_and_occurred_at"
    t.index ["nas_router_id"], name: "index_router_status_logs_on_nas_router_id"
    t.index ["tenant_id", "occurred_at"], name: "index_router_status_logs_on_tenant_id_and_occurred_at"
  end

  create_table "router_statuses", force: :cascade do |t|
    t.integer "tenant_id"
    t.string "ip"
    t.boolean "reachable"
    t.text "response"
    t.datetime "checked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
  end

  create_table "router_user_counters", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "router_name", null: false
    t.string "username", null: false
    t.bigint "last_bytes", default: 0, null: false
    t.index ["account_id", "router_name", "username"], name: "idx_router_user_counters_unique", unique: true
  end

  create_table "sessions", force: :cascade do |t|
    t.string "welcome_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "sip_extensions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "extension", null: false
    t.string "name", null: false
    t.string "transport", default: "transport-udp", null: false
    t.boolean "enabled", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "kind", default: "webrtc", null: false
    t.string "pbx_id", null: false
    t.index ["account_id", "extension"], name: "index_sip_extensions_on_account_id_and_extension", unique: true
    t.index ["account_id"], name: "index_sip_extensions_on_account_id"
    t.index ["extension"], name: "index_sip_extensions_on_extension", unique: true
    t.index ["pbx_id"], name: "index_sip_extensions_on_pbx_id", unique: true
  end

  create_table "sms", force: :cascade do |t|
    t.string "user"
    t.string "message"
    t.datetime "date"
    t.string "status"
    t.string "admin_user"
    t.string "system_user"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "sms_provider_settings", force: :cascade do |t|
    t.string "sms_provider"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_sms_provider_settings_on_account_id"
  end

  create_table "sms_settings", force: :cascade do |t|
    t.string "api_key"
    t.string "api_secret"
    t.string "sender_id"
    t.string "short_code"
    t.string "username"
    t.integer "accoun_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "sms_provider"
    t.integer "account_id"
    t.string "partnerID"
    t.datetime "sms_setting_updated_at"
    t.integer "tenant_id"
    t.index ["account_id", "sms_provider"], name: "index_sms_settings_on_account_and_provider", unique: true
    t.index ["account_id"], name: "index_sms_settings_on_account_id"
    t.index ["sms_provider"], name: "index_sms_settings_on_sms_provider"
  end

  create_table "sms_templates", force: :cascade do |t|
    t.string "send_voucher_template"
    t.string "voucher_template"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "speed_test_results", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "subscriber_id", null: false
    t.bigint "nas_router_id"
    t.float "download_mbps", null: false
    t.float "upload_mbps", null: false
    t.integer "ping_ms"
    t.integer "jitter_ms"
    t.float "plan_speed_mbps"
    t.float "percent_of_plan"
    t.string "status", default: "healthy"
    t.datetime "tested_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_speed_test_results_on_account_id"
    t.index ["nas_router_id"], name: "index_speed_test_results_on_nas_router_id"
    t.index ["subscriber_id", "tested_at"], name: "index_speed_test_results_on_subscriber_id_and_tested_at"
    t.index ["subscriber_id"], name: "index_speed_test_results_on_subscriber_id"
  end

  create_table "subscriber_invoices", force: :cascade do |t|
    t.string "item"
    t.datetime "due_date"
    t.datetime "invoice_date"
    t.string "invoice_number"
    t.integer "amount"
    t.string "status"
    t.string "description"
    t.string "quantity"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "subscriber_id"
    t.integer "subscription_id"
  end

  create_table "subscriber_settings", force: :cascade do |t|
    t.string "prefix"
    t.string "minimum_digits"
    t.integer "account_id"
    t.boolean "use_autogenerated_number_as_ppoe_username", default: false
    t.boolean "notify_user_account_created", default: false
    t.boolean "send_reminder_sms_expiring_subscriptions", default: false
    t.integer "account_number_starting_value", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "use_autogenerated_number_as_ppoe_password", default: false
    t.boolean "enable_customer_portal", default: false
    t.string "installation_fee"
    t.boolean "subscriber_welcome_message"
    t.boolean "lock_account_to_mac"
    t.boolean "notify_user_payment_received", default: false
    t.boolean "invoice_created_or_paid", default: false
    t.boolean "expiration_reminder", default: false
    t.string "expiration_reminder_minutes"
    t.string "expiration_reminder_hours"
    t.string "expiration_reminder_days"
  end

  create_table "subscriber_transactions", force: :cascade do |t|
    t.string "type"
    t.string "credit"
    t.string "debit"
    t.string "date"
    t.string "title"
    t.string "description"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "account_number"
    t.integer "subscriber_id"
    t.string "transaction_type"
  end

  create_table "subscriber_wallet_balances", force: :cascade do |t|
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "subscriber_id"
    t.string "amount"
  end

  create_table "subscribers", force: :cascade do |t|
    t.string "name"
    t.string "ppoe_username"
    t.string "ppoe_password"
    t.string "email"
    t.string "ppoe_package"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "date_registered"
    t.datetime "valid_until"
    t.integer "account_id"
    t.string "ref_no"
    t.serial "sequence_number"
    t.string "package_name"
    t.string "installation_fee"
    t.string "subscriber_discount"
    t.string "second_phone_number"
    t.string "router_name"
    t.string "mikrotik_user_id"
    t.string "phone_number"
    t.string "ppoe_secrets_id"
    t.string "last_renewed"
    t.datetime "expires"
    t.boolean "online"
    t.string "location_name"
    t.string "latitude"
    t.string "longitude"
    t.string "buildin_name"
    t.string "house_number"
    t.string "building_name"
    t.datetime "expiration"
    t.datetime "registration_date"
    t.text "location", default: [], array: true
    t.string "password_digest"
    t.string "node"
    t.string "status"
    t.string "nas_router"
    t.index ["ref_no"], name: "index_subscribers_on_ref_no", unique: true
  end

  create_table "subscriptions", force: :cascade do |t|
    t.string "name"
    t.string "phone"
    t.string "package"
    t.string "status"
    t.datetime "last_subscribed"
    t.datetime "expiry"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.string "price"
    t.string "ip_address"
    t.string "pppoe_username"
    t.string "pppoe_password"
    t.string "type"
    t.string "ppoe_password"
    t.string "ppoe_username"
    t.string "phone_number"
    t.string "network_name"
    t.string "validity_period_units"
    t.string "validity"
    t.integer "subscriber_id"
    t.string "service_type"
    t.string "mac_address"
    t.datetime "expiration_date"
    t.string "package_name"
    t.datetime "expiration_sms_sent_at"
    t.datetime "expiry_reminder_sent_at"
    t.datetime "invoice_expired_created_at"
    t.boolean "include_installation_fee", default: false
    t.string "installation_fee"
    t.string "billing_mode"
  end

  create_table "support_tickets", force: :cascade do |t|
    t.string "issue_description"
    t.string "status"
    t.string "priority"
    t.string "agent"
    t.string "ticket_number"
    t.string "customer"
    t.string "name"
    t.string "email"
    t.string "phone_number"
    t.datetime "date_created"
    t.string "ticket_category"
    t.datetime "date_closed"
    t.string "agent_review"
    t.string "agent_response"
    t.integer "account_id"
    t.datetime "date_of_creation"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.serial "sequence_number"
    t.integer "subscriber_id"
    t.string "access_token"
    t.datetime "technician_updated_at"
    t.index ["access_token"], name: "index_support_tickets_on_access_token", unique: true
  end

  create_table "system_admin_email_settings", force: :cascade do |t|
    t.string "smtp_host"
    t.string "smtp_username"
    t.string "sender_email"
    t.string "smtp_password"
    t.string "api_keydomain"
    t.integer "system_admin_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "system_admin_settings", force: :cascade do |t|
    t.boolean "login_with_passkey"
    t.boolean "use_sms_authentication", default: false
    t.boolean "use_email_authentication", default: false
    t.integer "system_admin_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "system_admin_sms", force: :cascade do |t|
    t.string "user"
    t.string "message"
    t.string "status"
    t.datetime "date"
    t.string "system_user"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "sms_provider"
    t.integer "account_id"
    t.integer "subscriber_id"
    t.index ["account_id"], name: "index_system_admin_sms_on_account_id"
    t.index ["created_at"], name: "index_system_admin_sms_on_created_at"
  end

  create_table "system_admin_web_authn_credentials", force: :cascade do |t|
    t.string "webauthn_id"
    t.string "public_key"
    t.integer "sign_count"
    t.integer "system_admin_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "system_admins", force: :cascade do |t|
    t.string "user_name"
    t.string "password_digest"
    t.string "email"
    t.string "verification_token"
    t.boolean "email_verified", default: false
    t.string "role"
    t.string "fcm_token"
    t.string "webauthn_id"
    t.jsonb "webauthn_authenticator_attachment"
    t.boolean "login_with_passkey", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "phone_number_verified"
    t.string "phone_number"
    t.boolean "system_admin_phone_number_verified", default: false
    t.string "system_admin_phone_number"
    t.string "otp"
    t.boolean "use_sms_authentication", default: false
  end

  create_table "system_announcements", force: :cascade do |t|
    t.string "title", null: false
    t.text "body", null: false
    t.string "announcement_type", default: "general", null: false
    t.string "priority", default: "medium", null: false
    t.boolean "active", default: true, null: false
    t.datetime "published_at", null: false
    t.datetime "expires_at"
    t.string "created_by"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_system_announcements_on_active"
    t.index ["published_at"], name: "index_system_announcements_on_published_at"
  end

  create_table "system_metrics", force: :cascade do |t|
    t.string "cpu_usage"
    t.string "memory_total"
    t.string "memory_free"
    t.string "disk_total"
    t.string "disk_free"
    t.string "load_average"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "memory_used"
    t.string "disk_used"
    t.string "uptime"
  end

  create_table "technicians", force: :cascade do |t|
    t.string "email"
    t.string "username"
    t.string "phone_number"
    t.string "password_digest"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "password"
    t.datetime "last_login_at"
    t.string "status"
    t.string "first_name"
    t.string "last_name"
    t.boolean "is_email_verified"
  end

  create_table "template_locations", force: :cascade do |t|
    t.string "name"
    t.string "location"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "template_type"
  end

  create_table "temporary_sessions", force: :cascade do |t|
    t.string "session"
    t.string "ip"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "paid"
    t.boolean "connected", default: false
    t.string "hotspot_package"
    t.string "voucher_code"
    t.string "phone_number"
    t.string "mac"
    t.string "checkout_request_id"
    t.integer "hotspot_voucher_id"
    t.string "status"
    t.string "device_name"
    t.string "device_mac"
    t.string "device_type"
    t.string "payment_type"
    t.bigint "tv_plan_id"
    t.string "payment_gateway", default: "mpesa"
    t.string "compensation_status"
    t.datetime "compensated_at"
    t.integer "compensated_minutes"
    t.index ["compensation_status"], name: "index_temporary_sessions_on_compensation_status"
    t.index ["connected"], name: "index_temporary_sessions_on_connected"
    t.index ["hotspot_package"], name: "index_temporary_sessions_on_hotspot_package"
    t.index ["ip"], name: "index_temporary_sessions_on_ip"
    t.index ["mac"], name: "index_temporary_sessions_on_mac"
    t.index ["paid"], name: "index_temporary_sessions_on_paid"
    t.index ["phone_number"], name: "index_temporary_sessions_on_phone_number"
    t.index ["session"], name: "index_temporary_sessions_on_session", unique: true
    t.index ["status"], name: "index_temporary_sessions_on_status"
    t.index ["tv_plan_id"], name: "index_temporary_sessions_on_tv_plan_id"
    t.index ["voucher_code"], name: "index_temporary_sessions_on_voucher_code"
  end

  create_table "tenant_sms_wallet_transactions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "tenant_sms_wallet_id", null: false
    t.string "transaction_type", null: false
    t.integer "quantity", null: false
    t.decimal "amount", precision: 10, scale: 2
    t.string "reference"
    t.string "status", default: "completed"
    t.string "checkout_request_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "invoice_number"
    t.index ["account_id"], name: "index_tenant_sms_wallet_transactions_on_account_id"
    t.index ["checkout_request_id"], name: "index_tenant_sms_wallet_transactions_on_checkout_request_id"
    t.index ["reference"], name: "index_tenant_sms_wallet_transactions_on_reference"
    t.index ["tenant_sms_wallet_id"], name: "index_tenant_sms_wallet_transactions_on_tenant_sms_wallet_id"
  end

  create_table "tenant_sms_wallets", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "balance", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_tenant_sms_wallets_on_account_id", unique: true
  end

  create_table "ticket_settings", force: :cascade do |t|
    t.string "prefix"
    t.string "minimum_digits"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "ticket_updates", force: :cascade do |t|
    t.bigint "support_ticket_id", null: false
    t.string "status"
    t.text "remark"
    t.string "updated_by"
    t.string "source", default: "admin"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["support_ticket_id"], name: "index_ticket_updates_on_support_ticket_id"
  end

  create_table "tuma_settings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "business_email"
    t.string "api_key"
    t.string "cached_token"
    t.datetime "token_expires_at"
    t.boolean "enabled", default: false
    t.boolean "use_for_hotspot", default: false
    t.boolean "use_for_tv_plans", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_tuma_settings_on_account_id", unique: true
  end

  create_table "tv_plans", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "name", null: false
    t.decimal "price", precision: 10, scale: 2, default: "0.0"
    t.integer "validity"
    t.string "validity_period_units", default: "hours"
    t.integer "download_limit"
    t.integer "upload_limit"
    t.string "nas_router"
    t.boolean "active", default: true
    t.integer "position", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "nas_router_id"
    t.integer "max_devices", default: 1, null: false
    t.index ["account_id"], name: "index_tv_plans_on_account_id"
    t.index ["nas_router_id"], name: "index_tv_plans_on_nas_router_id"
  end

  create_table "user_groups", force: :cascade do |t|
    t.string "name"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "users", force: :cascade do |t|
    t.string "email"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "password_digest"
    t.string "username"
    t.integer "account_id"
    t.string "phone_number"
    t.string "webauthn_id"
    t.jsonb "webauthn_authenticator_attachment"
    t.boolean "locked_account", default: false
    t.datetime "locked_at"
    t.boolean "can_manage_subscriber", default: false
    t.boolean "can_read_read_subscriber", default: false
    t.boolean "can_manage_ticket_settings", default: false
    t.boolean "can_read_ticket_settings", default: false
    t.boolean "can_read_ppoe_package", default: false
    t.boolean "can_manage_ppoe_package", default: false
    t.boolean "can_manage_company_setting", default: false
    t.boolean "can_read_company_setting", default: false
    t.boolean "can_manage_email_setting", default: false
    t.boolean "can_read_email_setting", default: false
    t.boolean "can_manage_hotspot_packages", default: false
    t.boolean "can_read_hotspot_packages", default: false
    t.boolean "can_manage_ip_pool", default: false
    t.boolean "can_read_ip_pool", default: false
    t.boolean "can_manage_nas_routers", default: false
    t.boolean "can_read_nas_routers", default: false
    t.boolean "can_manage_router_setting", default: false
    t.boolean "can_manage_sms", default: false
    t.boolean "can_read_sms", default: false
    t.boolean "can_manage_sms_settings", default: false
    t.boolean "can_read_sms_settings", default: false
    t.boolean "can_manage_subscriber_setting", default: false
    t.boolean "can_read_subscriber_setting", default: false
    t.boolean "can_manage_subscription", default: false
    t.boolean "can_read_subscription", default: false
    t.boolean "can_read_support_tickets", default: false
    t.boolean "can_manage_users", default: false
    t.boolean "can_read_users", default: false
    t.boolean "can_manage_zones", default: false
    t.boolean "can_read_zones", default: false
    t.datetime "date_registered"
    t.boolean "send_password_via_sms", default: false
    t.boolean "send_password_via_email", default: false
    t.boolean "can_read_router_setting", default: false
    t.boolean "can_manage_user_setting", default: false
    t.boolean "can_read_user_setting", default: false
    t.boolean "can_manage_support_tickets", default: false
    t.boolean "can_read_user_settings", default: false
    t.boolean "can_manage_user_settings", default: false
    t.string "role"
    t.boolean "can_manage_free_radius", default: false
    t.boolean "can_read_free_radius", default: false
    t.boolean "can_manage_mpesa_settings", default: false
    t.boolean "can_read_mpesa_settings", default: false
    t.boolean "can_reboot_router", default: false
    t.boolean "can_manage_user_group"
    t.boolean "can_read_user_group"
    t.boolean "can_manage_hotspot_template", default: false
    t.boolean "can_read_hotspot_template", default: false
    t.boolean "can_manage_hotspot_voucher", default: false
    t.boolean "can_read_hotspot_voucher", default: false
    t.boolean "can_manage_hotspot_settings", default: false
    t.boolean "can_read_hotspot_settings", default: false
    t.datetime "password_reset_sent_at"
    t.string "password_reset_token"
    t.string "status"
    t.datetime "last_login_at"
    t.string "otp_secret"
    t.text "otp_backup_codes", default: [], array: true
    t.boolean "otp_verified"
    t.datetime "last_activity_active"
    t.boolean "inactive"
    t.boolean "check_is_inactive"
    t.string "fcm_token"
    t.boolean "can_create_lead", default: false
    t.boolean "can_read_lead", default: false
    t.boolean "can_create_calendar_events", default: false
    t.boolean "can_read_calendar_events", default: false
    t.boolean "can_upload_subscriber", default: false
    t.boolean "can_send_bulk_sms", default: false
    t.boolean "can_send_single_sms", default: false
    t.boolean "can_read_ip_networks", default: false
    t.boolean "can_create_ip_networks", default: false
    t.boolean "can_create_wireguard_configuration", default: false
    t.boolean "can_read_task_setting", default: false
    t.boolean "can_create_task_setting", default: false
    t.boolean "can_create_license_setting", default: false
    t.boolean "can_read_license_setting", default: false
    t.boolean "can_manage_networks", default: false
    t.boolean "can_read_networks", default: false
    t.boolean "can_manage_private_ips", default: false
    t.boolean "can_read_private_ips", default: false
    t.boolean "can_read_invoice"
    t.boolean "can_manage_invoice"
    t.boolean "can_read_equipment"
    t.boolean "can_manage_equipment"
    t.boolean "first_login", default: true
    t.string "wallet_pin"
    t.string "withdrawal_otp"
    t.datetime "withdrawal_otp_sent_at"
    t.boolean "wallet_admin", default: false
    t.datetime "password_changed_at"
    t.string "reset_code_digest"
    t.datetime "reset_code_sent_at"
    t.integer "reset_attempts", default: 0, null: false
    t.index ["email"], name: "index_users_on_email"
  end

  create_table "wallet_audits", force: :cascade do |t|
    t.string "admin"
    t.string "amount"
    t.string "ip_address"
    t.string "action"
    t.integer "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "wireguard_peers", force: :cascade do |t|
    t.string "public_key"
    t.string "allowed_ips"
    t.integer "persistent_keepalive"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.string "private_ip"
    t.string "status"
  end

  create_table "withdrawals", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "wallet_type", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "phone_number", null: false
    t.string "status", default: "pending", null: false
    t.string "description"
    t.string "idempotency_key"
    t.text "error_message"
    t.datetime "paid_out_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "created_at"], name: "index_withdrawals_on_account_id_and_created_at"
    t.index ["account_id"], name: "index_withdrawals_on_account_id"
    t.index ["idempotency_key"], name: "index_withdrawals_on_idempotency_key"
  end

  create_table "zones", force: :cascade do |t|
    t.string "name"
    t.string "zone_code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "ad_events", "accounts"
  add_foreign_key "ad_events", "ad_settings"
  add_foreign_key "adguard_clients", "accounts"
  add_foreign_key "adguard_settings", "accounts"
  add_foreign_key "adguard_settings", "nas_routers"
  add_foreign_key "appearance_settings", "accounts"
  add_foreign_key "collector_bag_movements", "accounts"
  add_foreign_key "collector_bag_movements", "collector_buildings"
  add_foreign_key "collector_bag_movements", "collector_customers"
  add_foreign_key "collector_buildings", "accounts"
  add_foreign_key "collector_customers", "accounts"
  add_foreign_key "collector_customers", "collector_buildings"
  add_foreign_key "collector_invoices", "accounts"
  add_foreign_key "collector_invoices", "collector_buildings", on_delete: :nullify
  add_foreign_key "collector_invoices", "collector_customers", on_delete: :nullify
  add_foreign_key "collector_manual_entries", "accounts"
  add_foreign_key "collector_pickups", "accounts"
  add_foreign_key "collector_pickups", "collector_buildings"
  add_foreign_key "collector_schedules", "accounts"
  add_foreign_key "collector_schedules", "collector_buildings"
  add_foreign_key "collector_transactions", "accounts"
  add_foreign_key "collector_transactions", "collector_buildings", on_delete: :nullify
  add_foreign_key "collector_transactions", "collector_customers"
  add_foreign_key "default_system_ad_settings", "accounts"
  add_foreign_key "grace_period_settings", "accounts"
  add_foreign_key "hotspot_app_notifications", "accounts"
  add_foreign_key "hotspot_app_sessions", "accounts"
  add_foreign_key "hotspot_blocked_numbers", "accounts"
  add_foreign_key "hotspot_loyalty_activities", "accounts"
  add_foreign_key "hotspot_loyalty_activities", "hotspot_loyalty_points"
  add_foreign_key "hotspot_loyalty_points", "accounts"
  add_foreign_key "hotspot_loyalty_settings", "accounts"
  add_foreign_key "incidents", "accounts"
  add_foreign_key "invoice_payments", "accounts"
  add_foreign_key "invoice_payments", "invoices"
  add_foreign_key "ip_bindings", "tv_plans"
  add_foreign_key "ip_pools", "accounts"
  add_foreign_key "ip_pools", "nas_routers"
  add_foreign_key "maintenance_settings", "accounts"
  add_foreign_key "market_events", "market_listings"
  add_foreign_key "market_listings", "market_buyers"
  add_foreign_key "market_payments", "market_buyers"
  add_foreign_key "market_payments", "market_listings"
  add_foreign_key "network_devices", "accounts"
  add_foreign_key "network_devices", "pops"
  add_foreign_key "package_routers", "ip_pools"
  add_foreign_key "package_routers", "nas_routers"
  add_foreign_key "package_routers", "packages"
  add_foreign_key "payhero_channels", "accounts"
  add_foreign_key "payment_gateway_otps", "accounts"
  add_foreign_key "payment_gateway_otps", "users"
  add_foreign_key "payment_gateway_pin_settings", "accounts"
  add_foreign_key "payment_gateway_settings", "accounts"
  add_foreign_key "paystack_settings", "accounts"
  add_foreign_key "promotional_plans", "hotspot_packages"
  add_foreign_key "router_status_logs", "nas_routers"
  add_foreign_key "sip_extensions", "accounts"
  add_foreign_key "temporary_sessions", "tv_plans"
  add_foreign_key "ticket_updates", "support_tickets"
  add_foreign_key "tv_plans", "accounts"
  add_foreign_key "tv_plans", "nas_routers", on_delete: :nullify
  add_foreign_key "withdrawals", "accounts"
end
