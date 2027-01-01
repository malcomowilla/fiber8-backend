require 'sidekiq/web'


Rails.application.routes.draw do
  resources :ip_bindings
  resources :partners
  resources :access_point_settings
  resources :access_points
  resources :subscriber_transactions
  resources :hotspot_and_dial_plans
  resources :subscriber_wallet_balances
  resources :subscriber_invoices
  resources :pp_poe_mpesa_revenues
  resources :nas_settings
  resources :hotspot_customizations
  resources :template_locations
  resources :company_financial_records
  resources :temporary_sessions
  resources :hotspot_mpesa_revenues
  resources :dial_mpesa_settings
  resources :ad_settings
  resources :ads
  resources :drawings
  resources :google_maps
  resources :technicians
  resources :company_ids
  resources :onus
  resources :equipment
  resources :invoices
  resources :activty_logs
  resources :customer_portals
  resources :general_settings
  resources :wireguard_peers
  resources :calendar_settings
  resources :calendar_events
  resources :event_titles
  resources :change_logs
  resources :client_leads
  resources :company_leads
  resources :license_settings
  resources :ip_networks
  resources :nodes
  resources :sms_provider_settings
  resources :user_groups
  resources :dial_up_mpesa_settings
  resources :hotspot_mpesa_settings
  # resources :hotspot_plans
  # resources :pp_poe_plans
  resources :isp_subscriptions
  resources :hotspot_settings
  resources :sms_templates
  resources :hotspot_subscriptions
  get "add_user_profile_id_and_user_id_to_hotspot_vouchers/user_manager_user_id"
  get "add_user_profile_id_and_user_id_to_hotspot_vouchers/user_profile_id"
  resources :hotspot_vouchers
  resources :hotspot_templates
  resources :admin_settings
 
  resources :subscriber_settings
  resources :support_tickets
  resources :sms_settings
  resources :subscriptions
resources :hotspot_blocked_numbers, only: %i[index create destroy]
  # resources :sms
  resources :system_admin_web_authn_credentials
  resources :email_settings
  resources :system_admin_email_settings
  resources :system_admin_sms
  resources :system_admins
  resources :company_settings
  resources :router_settings
  resources :hotspot_packages
  resource :ticket_settings
  # resources :pppoe_plans
  # resources :hotspot_plans


  # namespace :api do
  #   resources :pppoe_plans, only: [:index, :create, :update]
  #   resources :hotspot_plans, only: [:index, :create, :update]
  # end
  # allow_get_admin_settings
 
mount ActionCable.server => '/cable'
mount Sidekiq::Web => "/sidekiq" 

scope '/api' do
      resources :ip_bindings
resources :hotspot_blocked_numbers, only: %i[index create destroy]
    resources :access_point_settings
    resources :partners

    resources :subscriber_transactions
    resources :access_points

    resources :hotspot_and_dial_plans

    resources :subscriber_wallet_balances
    resources :subscriber_invoices
    resources :pp_poe_mpesa_revenues
    resources :nas_settings

    resources :hotspot_customizations
    resources :company_financial_records
    resources :template_locations

    resources :dial_mpesa_settings
  resources :hotspot_mpesa_revenues

    resources :onus
    resources :ad_settings
    resources :drawings
resources :company_ids
  resources :google_maps
 resources :ads
    resources :invoices
  resources :equipment
  resources :calendar_settings
  resources :activty_logs
  resources :invoices
  resources :technicians

  resources :license_settings
  resources :company_leads
  resources :nodes
  resources :client_leads
    resources :change_logs
    resources :calendar_events

  resources :general_settings




resources :pops, only: %i[create update destroy]
resources :network_devices, only: %i[create update destroy]
resources :network_connections, only: %i[create update destroy]



  resources :user_groups
  resources :ip_networks
  resources :subscriptions
  resources :sms_provider_settings                                   
  resources :dial_up_mpesa_settings
  resources :hotspot_mpesa_settings
  resources :sms_templates
  resources :support_tickets
  resource :ticket_settings
  resources :subscriber_settings
  resources :email_settings
  resources :hotspot_packages
  resources :sms_settings
  resources :admin_settings
  resources :hotspot_templates
  resources :hotspot_vouchers
  resources :hotspot_settings
  resources :hotspot_subscriptions
    resources :wireguard_peers
  # resources :pp_poe_plans
  # resources :hotspot_plans
  resources :system_admin_sms

resources :pops
resources :network_devices
resources :network_connections
  # resources :pppoe_plans
  # resources :hotspot_plans
resources :promotional_plans, only: [:index, :show, :create, :update, :destroy]
resources :tv_plans, only: [:index, :create, :update, :destroy]
resources :client_support_tickets, only: [:index, :create, :show]
resource :tuma_settings, only: [:show, :update]
resources :hotspot_sms_templates, only: [:index, :update]
resources :system_announcements, only: [:index, :create, :update, :destroy]
resource :appearance_settings, only: [:show, :create]
resource :paystack_settings, only: [:show, :update], controller: 'paystack_settings'
resource :payment_gateway_settings, only: [:show, :update]

resources :incidents, only: [:index, :create, :show, :update, :destroy] do
  member { post :compensate }
  collection { get :preview_affected }
  collection { get :stats } 
end
resource :grace_period_setting, only: [:show, :update], controller: 'grace_period_settings'

resources :payhero_channels, only: [:index, :create, :destroy] do
  member { patch :set_default }
end
end

get '/api/nas_routers/:id/reachability_stats', to: 'nas_routers#reachability_stats'

resources :nas_routers, path: 'nas_routers' do
  member do
    post :remote_winbox_session
    delete 'winbox_session', action: :stop_winbox_session
    get :reachability_stats        
  end
end



resources :incidents, only: [:index, :create, :show, :update, :destroy] do
  member { post :compensate }
  collection { get :preview_affected }
    collection { get :stats } 

end
resource :grace_period_setting, only: [:show, :update], controller: 'grace_period_settings'
post '/api/hotspot_compensations/bulk', to: 'hotspot_compensations#bulk'


resources :nas_routers, path: 'nas_routers' do
  member do
    post :remote_winbox_session         # starts the relay (existing action)
    delete 'winbox_session', action: :stop_winbox_session   # stops it early
  end
end


post   '/api/app/fcm_token',                to: 'hotspot_app_connection#fcm_token'
get    '/api/app/status',                   to: 'hotspot_app_connection#status'
post   '/api/app/disconnect',               to: 'hotspot_app_connection#disconnect'
delete '/api/hotspot_app_broadcasts/:id',   to: 'hotspot_app_broadcasts#destroy'
post   '/api/hotspot_app_broadcasts/test',  to: 'hotspot_app_broadcasts#send_test'

get  '/api/app/notifications',      to: 'hotspot_app_inbox#index'
get  '/api/hotspot_app_broadcasts', to: 'hotspot_app_broadcasts#index'
post '/api/hotspot_app_broadcasts', to: 'hotspot_app_broadcasts#create'


get    '/api/app/routers',   to: 'hotspot_app#routers'
post   '/api/app/login',     to: 'hotspot_app#login'
delete '/api/app/logout',    to: 'hotspot_app#logout'
post   '/api/app/fcm_token', to: 'hotspot_app#fcm_token'
post   '/api/app/locate',    to: 'hotspot_app#locate'
get    '/api/app/dashboard', to: 'hotspot_app#dashboard'
get    '/api/app/purchases', to: 'hotspot_app#purchases'
get    '/api/app/tv_devices', to: 'hotspot_app#tv_devices'


get    '/api/adguard/settings',      to: 'adguard#settings'
patch  '/api/adguard/settings',      to: 'adguard#update_settings'
get    '/api/adguard/scripts',       to: 'adguard#scripts'
post   '/api/adguard/detect',        to: 'adguard#detect'
post   '/api/adguard/connect',       to: 'adguard#connect'
get    '/api/adguard/diagnose',      to: 'adguard#diagnose'
post   '/api/adguard/apply_rules',   to: 'adguard#apply_rules'
post   '/api/adguard/configure',     to: 'adguard#configure'
get    '/api/adguard/health',        to: 'adguard#health'
post   '/api/adguard/container/:op', to: 'adguard#container_action'
get    '/api/adguard/stats',         to: 'adguard#stats'
get    '/api/adguard/clients',       to: 'adguard#clients'
post   '/api/adguard/clients',       to: 'adguard#create_client'
patch  '/api/adguard/clients/:id',   to: 'adguard#update_client'
delete '/api/adguard/clients/:id',   to: 'adguard#destroy_client'

# collectors (dashboard Market tab)
get  '/api/collector/market',           to: 'market#index'
post '/api/collector/market/:id/track', to: 'market#track'




# public: prices (landing page + buyer portal read this)
get    '/api/market/pricing',        to: 'market_buyers#pricing'

# M-Pesa calls this after the buyer enters their PIN (keep the word "mpesa" out of the path, Safaricom can reject it)
post   '/api/market/payment_callback', to: 'market_payment_callbacks#create'

post   '/api/market/buyers/signup', to: 'market_buyers#signup'
post   '/api/market/buyers/login',  to: 'market_buyers#login'
delete '/api/market/buyers/logout', to: 'market_buyers#logout'
get    '/api/market/buyers/me',     to: 'market_buyers#me'

# buyer's own listings
get    '/api/market/my_listings',                         to: 'market_buyer_listings#index'
post   '/api/market/my_listings',                         to: 'market_buyer_listings#create'
patch  '/api/market/my_listings/:id',                     to: 'market_buyer_listings#update'
post   '/api/market/my_listings/:id/pause',               to: 'market_buyer_listings#pause'
post   '/api/market/my_listings/:id/resume',              to: 'market_buyer_listings#resume'
post   '/api/market/my_listings/:id/pay',                 to: 'market_buyer_listings#pay'
get    '/api/market/my_listings/:id/payment_status',      to: 'market_buyer_listings#payment_status'



# collectors (dashboard Market tab)
get  '/api/market',            to: 'market#index'
post '/api/market/:id/track',  to: 'market#track'

# system admin
get   '/api/market_admin/overview',                to: 'market_admin#overview'
get   '/api/market_admin/buyers',                  to: 'market_admin#buyers'
patch '/api/market_admin/buyers/:id',              to: 'market_admin#update_buyer'
get   '/api/market_admin/listings',                to: 'market_admin#listings'
post  '/api/market_admin/listings/:id/approve',    to: 'market_admin#approve'
post  '/api/market_admin/listings/:id/reject',     to: 'market_admin#reject'
post  '/api/market_admin/listings/:id/mark_paid',  to: 'market_admin#mark_paid'
post  '/api/market_admin/listings/:id/extend',     to: 'market_admin#extend'
post  '/api/market_admin/listings/:id/pause',      to: 'market_admin#pause'
post  '/api/market_admin/listings/:id/feature',    to: 'market_admin#feature'


post "/api/collector/password/forgot", to: "collector_password_resets#create"
post "/api/collector/password/reset",  to: "collector_password_resets#update"
get   "/api/collector/profile",          to: "collector_profile#show"
patch "/api/collector/profile",          to: "collector_profile#update"
post  "/api/collector/profile/password", to: "collector_profile#change_password"

get    "/api/collector/accounting",        to: "collector_accounting#show"
get    "/api/collector/accounting/export", to: "collector_accounting#export"
get    "/api/collector/entries",           to: "collector_manual_entries#index"
post   "/api/collector/entries",           to: "collector_manual_entries#create"
delete "/api/collector/entries/:id",       to: "collector_manual_entries#destroy"

get  "/api/payment_overview", to: "system_admins#payment_overview"      
# collector bag inventory
get  "/api/collector/bags",                   to: "collector_bags#index"
post "/api/collector/bags",                   to: "collector_bags#create"

# collector collection schedule
get  "/api/collector/schedules",              to: "collector_schedules#index"
put  "/api/collector/schedules/:building_id", to: "collector_schedules#update"
post "/api/collector/pickups",                to: "collector_schedules#pickup"

get   '/api/hotspot_loyalty_rewards',  to: 'hotspot_loyalty_settings#rewards'
patch '/api/hotspot_loyalty_rewards',  to: 'hotspot_loyalty_settings#update_rewards'
get   '/api/allow_get_loyalty_rewards', to: 'hotspot_vouchers#loyalty_rewards'
post  '/api/claim_loyalty_reward',      to: 'hotspot_vouchers#claim_loyalty_reward'



  get  '/api/call_center/ivr_inbound',          to: 'call_center_ivr#inbound'
  get  '/api/call_center/ivr_audio',            to: 'call_center_ivr#audio'
  post '/api/call_center/ivr_recording_upload', to: 'call_center_ivr#upload'

  get    '/api/call_center/extensions',                           to: 'call_center#extensions'
  post   '/api/call_center/extensions',                           to: 'call_center#create_extension'
  patch  '/api/call_center/extensions/:extension',                to: 'call_center#update_extension',  constraints: { extension: /\d{3,10}/ }
  delete '/api/call_center/extensions/:extension',                to: 'call_center#destroy_extension', constraints: { extension: /\d{3,10}/ }
  post   '/api/call_center/extensions/:extension/reset_password', to: 'call_center#reset_password',    constraints: { extension: /\d{3,10}/ }
  get    '/api/call_center/extensions/:extension/softphone',      to: 'call_center#softphone',         constraints: { extension: /\d{3,10}/ }

  get    '/api/call_center/live_calls',                           to: 'call_center#live_calls'
  get    '/api/call_center/stats',                                to: 'call_center#stats'
  get    '/api/call_center/calls',                                to: 'call_center#calls'
  get    '/api/call_center/recordings/:uniqueid',                 to: 'call_center#recording',         constraints: { uniqueid: /[^\/]+/ }

  get    '/api/call_center/settings',                             to: 'call_center_settings#show'
  patch  '/api/call_center/settings',                             to: 'call_center_settings#update'

  # Asterisk dialplan only (token-protected, no session)
  get    '/api/call_center/ivr_config',                           to: 'call_center_ivr#show'
  get    '/api/call_center/ivr_recording',                        to: 'call_center_ivr#recording'
post '/api/recover_session', to: 'hotspot_vouchers#recover_session'
post '/api/invoice_stk_push',      to: 'invoice_payments#stk_push'
get  '/api/invoice_payment_status', to: 'invoice_payments#status'
post '/api/invoice_stk_callback',  to: 'invoice_payments#stk_callback'
post '/invoice_stk_callback',  to: 'invoice_payments#stk_callback'


get  '/api/paid_not_connected/summary',    to: 'paid_not_connected#summary'
get  '/api/paid_not_connected',            to: 'paid_not_connected#index'
post '/api/paid_not_connected/compensate', to: 'paid_not_connected#compensate'
post '/api/paid_not_connected/dismiss',    to: 'paid_not_connected#dismiss'


post   "/api/collector/signup", to: "collector_auth#signup"
post   "/api/collector/login",  to: "collector_auth#login"
get    "/api/collector/me",     to: "collector_auth#me"
delete "/api/collector/logout", to: "collector_auth#logout"
 
# collector (signed in, scoped to their own account)
get    "/api/collector/dashboard",          to: "collector_dashboard#show"
post   "/api/collector/buildings",          to: "collector_buildings#create"
patch  "/api/collector/buildings/:id",      to: "collector_buildings#update"
delete "/api/collector/buildings/:id",      to: "collector_buildings#destroy"
post   "/api/collector/customers",          to: "collector_customers#create"
patch  "/api/collector/customers/:id",      to: "collector_customers#update"
delete "/api/collector/customers/:id",      to: "collector_customers#destroy"
post   "/api/collector/customers/:id/pay",  to: "collector_customers#pay"
post   "/api/collector/withdrawals",        to: "collector_wallet#withdraw"
get    "/api/collector/stats",              to: "collector_stats#show"
get    "/api/collector/reports(.:format)",  to: "collector_reports#show", defaults: { format: "json" }
get    "/api/collector/invoices",           to: "collector_invoices#index"
post   "/api/collector/invoices",           to: "collector_invoices#create"
post   "/api/collector/invoices/bulk",      to: "collector_invoices#bulk"
delete "/api/collector/invoices/:id",       to: "collector_invoices#destroy"
# system admin (these two live in SystemAdminsController, like client_accounts_overview)
get   "/api/collector_registrations",     to: "system_admins#collector_registrations"
patch "/api/collector_registrations/:id", to: "system_admins#update_collector_status"
delete "/api/collector_registrations/:id", to: "system_admins#destroy_collector"



  post   '/api/hotspot/portal/request_otp',        to: 'hotspot_portal#request_otp'
  post   '/api/hotspot/portal/verify_otp',         to: 'hotspot_portal#verify_otp'
  get    '/api/hotspot/portal/session',            to: 'hotspot_portal#session_info'
  get    '/api/hotspot/portal/my_devices',         to: 'hotspot_portal#my_devices'
  get    '/api/hotspot/portal/payments',           to: 'hotspot_portal#payments'
  patch  '/api/hotspot/portal/devices/:id/replace', to: 'hotspot_portal#replace_device'
  post '/api/hotspot/portal/login', to: 'hotspot_portal#login'

namespace :api do

  resource :hotspot_bypass_settings, only: [:show, :update]

  namespace :hotspot do
    namespace :portal do
      post   'login',       to: 'hotspot_portal#login'
      get    'session',     to: 'hotspot_portal#session'
      get    'my_devices',  to: 'hotspot_portal#my_devices'
      post   'add_device',  to: 'hotspot_portal#add_device'
      delete 'devices/:id', to: 'hotspot_portal#remove_device'
    end
  end
end

resources :promotional_plans, only: [:index, :show, :create, :update, :destroy]


resources :pops
resources :network_devices
resources :network_connections


resources :client_support_tickets, only: [:index, :create, :show]


resource :tuma_settings, only: [:show, :update]






resources :hotspot_sms_templates, only: [:index, :update]



get '/api/pppoe_revenue_yesterday', to: 'pp_poe_mpesa_revenues#yesterdays_revenue'
get  '/api/hotspot_broadcast',           to: 'hotspot_settings#get_broadcast'
post '/api/hotspot_broadcast',           to: 'hotspot_settings#save_broadcast'
get  'hotspot_broadcast',                to: 'hotspot_settings#get_broadcast'
post 'hotspot_broadcast',                to: 'hotspot_settings#save_broadcast'

get  '/api/allow_get_hotspot_broadcast', to: 'hotspot_settings#allow_get_hotspot_broadcast'
get  '/allow_get_hotspot_broadcast',     to: 'hotspot_settings#allow_get_hotspot_broadcast'

get  '/api/published_hotspot_designs',   to: 'hotspot_settings#published_designs'
get  'published_hotspot_designs',        to: 'hotspot_settings#published_designs'

# ISP self-onboarding
post "/api/access_applications/send_email_code", to: "access_applications#send_email_code"
post "/api/access_applications/verify_email",    to: "access_applications#verify_email"
get  "/api/access_applications/check_subdomain", to: "access_applications#check_subdomain"
post "/api/access_applications",                 to: "access_applications#create"
get  "/api/access_applications",                 to: "access_applications#index"
post "/api/access_applications/:id/approve",     to: "access_applications#approve"
post "/api/access_applications/:id/reject",      to: "access_applications#reject"


post '/api/nas_routers/:id/change_router_password', to: 'nas_routers#change_router_password'
post '/api/nas_routers/:id/reboot',                 to: 'nas_routers#reboot'
post '/api/make_limit_payment',              to: 'limit_payments#create'
get  '/api/limit_payment_status/:reference', to: 'limit_payments#status'
post '/limit_payment_callback',          to: 'limit_payments#callback'

post '/paystack_owitech_callback',     to: 'payhero_callbacks#hotspot_callback'
post '/api/paystack_owitech_callback', to: 'payhero_callbacks#hotspot_callback'


get '/api/hotspot_analytics', to: 'hotspot_analytics#show'
get '/hotspot_analytics', to: 'hotspot_analytics#show'
post '/api/packages/:id/sync', to: 'packages#sync'
post '/api/packages/sync_all', to: 'packages#sync_all'
get    '/api/ip_pools',                    to: 'ip_pools#index'
post   '/api/ip_pools',                    to: 'ip_pools#create'
patch  '/api/ip_pools/:id',                to: 'ip_pools#update'
delete '/api/ip_pools/:id',                to: 'ip_pools#destroy'

post   '/api/ip_pools/sync_all',           to: 'ip_pools#sync_all'
get    '/api/ip_pools/suggest_range',      to: 'ip_pools#suggest_range'
post   '/api/ip_pools/:id/sync',           to: 'ip_pools#sync'
get  '/api/referrals/current_invoice', to: 'referrals#current_invoice'
post '/api/referrals/apply_credit',    to: 'referrals#apply_credit'
 get   '/api/hotspot_loyalty_setting', to: 'hotspot_loyalty_settings#show'
  patch '/api/hotspot_loyalty_setting', to: 'hotspot_loyalty_settings#update'

  get '/api/hotspot_loyalty_customers',     to: 'hotspot_loyalty#index'
  get '/api/hotspot_loyalty_customers/:id', to: 'hotspot_loyalty#show'


get    '/api/referrals/my_code',       to: 'referrals#my_code'
get    '/api/referrals/my_referrals',  to: 'referrals#my_referrals'
get    '/api/referrals/my_earnings',   to: 'referrals#my_earnings'
post   '/api/referrals/withdraw',      to: 'referrals#withdraw'
get    '/api/referrals/terms',         to: 'referrals#terms'

post   '/api/outside_referrers/sign_up',   to: 'outside_referrers#sign_up'
post   '/api/outside_referrers/sign_in',   to: 'outside_referrers#sign_in'
delete '/api/outside_referrers/sign_out',  to: 'outside_referrers#sign_out'
get    '/api/outside_referrers/me',        to: 'outside_referrers#me'
get    '/api/outside_referrers/dashboard', to: 'outside_referrers#dashboard'
post   '/api/outside_referrers/withdraw',  to: 'outside_referrers#withdraw'
get    '/api/outside_referrers/terms',     to: 'outside_referrers#terms'

post '/referral_disburse_results',         to: 'referral_disbursements#results'
post '/referral_disburse_results_timeout', to: 'referral_disbursements#timeout'


post '/api/referral_disburse_results',         to: 'referral_disbursements#results'
post '/api/referral_disburse_results_timeout', to: 'referral_disbursements#timeout'




post 'hotspot_packages/:id/toggle_status', to: 'hotspot_packages#toggle_status'
post '/api/hotspot_packages/:id/toggle_status', to: 'hotspot_packages#toggle_status'
get   '/api/technician/tickets/:token', to: 'technician_tickets#show'
patch '/api/technician/tickets/:token', to: 'technician_tickets#update'
 get '/api/access_points', to: 'access_points#index'
post '/api/access_points', to: 'access_points#create'
patch '/api/access_points/:id', to: 'access_points#update'
delete '/api/access_points/:id', to: 'access_points#destroy'
patch '/api/access_points/:id/update_setup_status', to: 'access_points#update_setup_status'
get '/api/access_points/analytics', to: 'access_points#analytics'
get '/api/access_points/setup_instructions', to: 'access_points#setup_instructions'

get '/api/proxmox/nodes', to: 'proxmox#nodes'
  get '/api/proxmox/dashboard', to: 'proxmox#dashboard'
  get '/api/proxmox/nodes/:node/status', to: 'proxmox#node_status'
  get '/api/proxmox/nodes/:node/vms', to: 'proxmox#vms'
  get '/api/proxmox/nodes/:node/containers', to: 'proxmox#containers'


get  '/api/tenant_sms_wallet/stats',   to: 'tenant_sms_wallet#stats'
post '/api/tenant_sms_wallet/confirm', to: 'tenant_sms_wallet#confirm'
get  '/api/system_admins/sms_wallet_purchases', to: 'system_admins#sms_wallet_purchases'


get  '/api/platform_sms_balance', to: 'platform_sms#balance'

get  '/api/tenant_sms_wallet/balance',  to: 'tenant_sms_wallet#balance'
post '/api/tenant_sms_wallet/purchase', to: 'tenant_sms_wallet#purchase'
# post '/api/tenant_sms_wallet/confirm',  to: 'tenant_sms_wallet#confirm_purchase'

post '/api/paystack_settings/test_connection', to: 'paystack_settings#test_connection'
resource :paystack_settings, only: [:show, :update], controller: 'paystack_settings'
resource :payment_gateway_settings, only: [:show, :update]
post '/paystack_hotspot_callback', to: 'paystack_callbacks#hotspot_callback'
# post '/api/payment_reference_status', to: 'hotspot_vouchers#payment_reference_status'
get  '/api/payment_reference_status', to: 'hotspot_vouchers#payment_reference_status'


get    '/api/router_troubleshooting',                 to: 'router_troubleshooting#overview'
get    '/api/router_troubleshooting/:id/diagnostics', to: 'router_troubleshooting#diagnostics'
get    '/api/router_troubleshooting/:id/dhcp_leases', to: 'router_troubleshooting#dhcp_leases'
get    '/api/router_troubleshooting/:id/firewall',    to: 'router_troubleshooting#firewall_rules'
get    '/api/router_troubleshooting/:id/wireguard',   to: 'router_troubleshooting#wireguard_status'
get    '/api/router_troubleshooting/:id/hotspot',     to: 'router_troubleshooting#hotspot_status'
post   '/api/router_troubleshooting/:id/ping',        to: 'router_troubleshooting#ping'
post   '/api/router_troubleshooting/:id/ask',         to: 'router_troubleshooting#ask'

get   'network_map', to: 'network_map#index'
post  'network_map/sync', to: 'network_map#sync'
post  'network_map/kml_import', to: 'kml_imports#create'


post '/api/ip_bindings/:id/allow_replacement', to:'ip_bindings#allow_replacement'

resource :appearance_settings, only: [:show, :create]
resources :system_announcements, only: [:index, :create, :update, :destroy]
get 'system_announcements_active', to: 'system_announcements#active'
get '/api/system_announcements_active', to: 'system_announcements#active'

 get  '/api/speed_test/download',        to: 'speed_tests#download'
  post '/api/speed_test/upload',          to: 'speed_tests#upload'
  get  '/api/speed_test/ping',            to: 'speed_tests#ping'
  post '/api/speed_test/results',         to: 'speed_tests#create'
  get  '/api/speed_test/history',         to: 'speed_tests#history'
  post '/api/speed_test/results/:id/report', to: 'speed_tests#report_issue'




 get  'speed_test/download',        to: 'speed_tests#download'
  post 'speed_test/upload',          to: 'speed_tests#upload'
  get  'speed_test/ping',            to: 'speed_tests#ping'
  post 'speed_test/results',         to: 'speed_tests#create'
  get  'speed_test/history',         to: 'speed_tests#history'
  post 'speed_test/results/:id/report', to: 'speed_tests#report_issue'



get   '/api/network_map', to: 'network_map#index'
post  '/api/network_map/sync', to: 'network_map#sync'
post  '/api/network_map/kml_import', to: 'kml_imports#create'


resources :pops, only: %i[create update destroy]
resources :network_devices, only: %i[create update destroy]
resources :network_connections, only: %i[create update destroy]






get "/api/admin/transactions", to: "withdraw_wallet#transactions"
get    '/api/payment_gateway_pin',        to: 'payment_gateway_pin#show'
post   '/api/payment_gateway_pin/verify', to: 'payment_gateway_pin#verify'
patch  '/api/payment_gateway_pin',        to: 'payment_gateway_pin#update'
delete '/api/payment_gateway_pin',        to: 'payment_gateway_pin#destroy'
get    '/api/server_time',                to: 'server_time#show'

get '/api/top_pppoe_users', to: 'pp_poe_mpesa_revenues#top_customers'
get '/api/pppoe_most_popular_package', to: 'pp_poe_mpesa_revenues#most_popular_package'
delete 'system_admins/destroy_client/:id', to: 'system_admins#destroy_client'
delete '/api/system_admins/destroy_client/:id', to: 'system_admins#destroy_client'
delete 'delete_client/:id', to: 'system_admins#destroy_client'
delete '/api/delete_client/:id', to: 'system_admins#destroy_client'

post 'tuma_settings/test_connection', to: 'tuma_settings#test_connection'
post '/api/tuma_settings/test_connection', to: 'tuma_settings#test_connection'
post '/api/tuma_callback', to: 'tuma_callbacks#handle_payment'
post '/tuma_callback', to: 'tuma_callbacks#handle_payment'
post 'tuma/hotspot_callback/:session_token', to: 'tuma_callbacks#hotspot_callback'
post '/api/tuma/hotspot_callback/:session_token', to: 'tuma_callbacks#hotspot_callback'

post 'tuma/device_binding_callback/:session_token', to: 'tuma_callbacks#device_binding_callback'
post '/api/tuma/device_binding_callback/:session_token', to: 'tuma_callbacks#device_binding_callback'


get  'system_admin/support_tickets',        to: 'client_support_tickets#system_admin_index'
get  '/api/system_admin/support_tickets',        to: 'client_support_tickets#system_admin_index'

patch 'system_admin/support_tickets/:id',   to: 'client_support_tickets#system_admin_update'
patch '/api/system_admin/support_tickets/:id',   to: 'client_support_tickets#system_admin_update'

get  'system_admin/support_tickets_stats',  to: 'client_support_tickets#system_admin_stats'
get  '/api/system_admin/support_tickets_stats',  to: 'client_support_tickets#system_admin_stats'

# For the client expiry insight (used in dashboard below)
get 'system_admin/client_accounts_overview', to: 'system_admins#client_accounts_overview'

get '/api/system_admin/client_accounts_overview', to: 'system_admins#client_accounts_overview'


get '/invoice_payments', to: 'system_admins#invoice_payments'
get '/api/invoice_payments', to: 'system_admins#invoice_payments'

post '/api/nas_routers/:id/remote_winbox_session', to: 'nas_routers#remote_winbox_session'
delete '/api/nas_routers/:id/winbox_session', to: 'nas_routers#stop_winbox_session'
post '/api/payment_and_conected_status', to: 'hotspot_vouchers#payment_and_conected_status'

get '/api/allow_get_tv_plans', to: 'tv_plans#allow_get_tv_plans'
resources :tv_plans, only: [:index, :create, :update, :destroy]

  get  'default_system_ads',               to: 'default_system_ads#index'
  post 'default_system_ads/:id/toggle',    to: 'default_system_ads#toggle'
  get  'active_system_ad',                 to: 'default_system_ads#active'


  get  '/api/default_system_ads',               to: 'default_system_ads#index'
  post '/api/default_system_ads/:id/toggle',    to: 'default_system_ads#toggle'
  get  '/api/active_system_ad',                 to: 'default_system_ads#active'


get "/api/ad_engagement_trend", to: "ad_settings#ad_engagement_trend"
get "/ad_engagement_trend", to: "ad_settings#ad_engagement_trend"

post 'track_ad_event', to: 'ad_settings#track_ad_event'
get  'ad_stats',  to: 'ad_settings#ad_stats'

get 'hotspot_payment_funnel',    to: 'hotspot_mpesa_revenues#payment_funnel'
get 'hotspot_abandoned_sessions', to: 'hotspot_mpesa_revenues#abandoned_sessions'



get '/api/hotspot_payment_funnel',    to: 'hotspot_mpesa_revenues#payment_funnel'
get '/api/hotspot_abandoned_sessions', to: 'hotspot_mpesa_revenues#abandoned_sessions'


post '/api/track_ad_event', to: 'ad_settings#track_ad_event'
get  '/api/ad_stats',        to: 'ad_settings#ad_stats'
post 'hotspot_packages/:id/sync_to_mikrotik', to: 'hotspot_packages#sync_to_mikrotik'
post 'hotspot_vouchers/:id/sync_to_mikrotik', to: 'hotspot_vouchers#sync_to_mikrotik'
post 'hotspot_vouchers/bulk_sync_to_mikrotik', to: 'hotspot_vouchers#bulk_sync_to_mikrotik'

post '/api/hotspot_packages/bulk_sync_to_mikrotik', to:  "hotspot_packages#bulk_sync_to_mikrotik"
post '/hotspot_packages/bulk_sync_to_mikrotik', to: "hotspot_packages#bulk_sync_to_mikrotik"

post '/api/hotspot_packages/:id/sync_to_mikrotik', to: 'hotspot_packages#sync_to_mikrotik'
post '/api/hotspot_vouchers/:id/sync_to_mikrotik', to: 'hotspot_vouchers#sync_to_mikrotik'
post '/api/hotspot_vouchers/bulk_sync_to_mikrotik', to: 'hotspot_vouchers#bulk_sync_to_mikrotik'



get  '/network_map', to: 'network_map#index'
post '/network_map/sync', to: 'network_map#sync'


get  '/api/network_map', to: 'network_map#index'
post '/api/network_map/sync', to: 'network_map#sync'



post '/api/preview_page_design',   to: 'hotspot_settings#preview_page_design'
get  '/api/get_page_design',       to: 'hotspot_settings#get_page_design'
post '/api/save_page_design',      to: 'hotspot_settings#save_page_design'


post 'preview_page_design',   to: 'hotspot_settings#preview_page_design'
get  'get_page_design',       to: 'hotspot_settings#get_page_design'
post 'save_page_design',      to: 'hotspot_settings#save_page_design'








post "/api/hotspot_page_design", to: "hotspot_settings#save_page_design"
get  "/api/hotspot_page_design", to: "hotspot_settings#get_page_design"
post "/api/publish_hotspot_page", to: "hotspot_settings#publish_hotspot_page"




post "hotspot_page_design", to: "hotspot_settings#save_page_design"
get  "hotspot_page_design", to: "hotspot_settings#get_page_design"
post "publish_hotspot_page", to: "hotspot_settings#publish_hotspot_page"
get '/api/pppoe_revenue_today', to: 'pp_poe_mpesa_revenues#todays_revenue'
get '/api/pppoe_revenue_this_month', to: 'pp_poe_mpesa_revenues#this_month_revenue'
get '/pppoe_revenue_this_month', to: 'pp_poe_mpesa_revenues#this_month_revenue'

get '/pppoe_revenue_today', to: 'pp_poe_mpesa_revenues#todays_revenue'
get '/api/expiring_soon', to: 'subscribers#expiring_soon'

get 'expiring_soon', to: 'subscribers#expiring_soon'
get 'recently_expired', to: 'subscribers#recently_expired'
get '/api/recently_expired', to: 'subscribers#recently_expired'

get 'new_customers_this_month', to: 'subscribers#new_customers_this_month'
get '/api/new_customers_this_month', to: 'subscribers#new_customers_this_month'

get 'system_statistics', to: 'subscribers#system_statistics'
get '/api/system_statistics', to: 'subscribers#system_statistics'




get '/api/hotspot_active_promotions', to: 'promotional_plans#allow_get_active_promotions'
get '/hotspot_active_promotions', to: 'promotional_plans#allow_get_active_promotions'

  get '/api/maintenance_status', to: 'maintenance#status'
  post '/api/maintenance_mode',   to: 'maintenance#toggle'
post '/api/make_device_package_payment', to: 'ip_bindings#make_device_package_payment'
post '/make_device_package_payment', to: 'ip_bindings#make_device_package_payment'



  get '/maintenance_status', to: 'maintenance#status'
  post '/maintenance_mode',   to: 'maintenance#toggle'
get "/api/hotspot_sessions/free_trial_devices", to: "hotspot_sessions#free_trial_devices"
delete "/api/hotspot_sessions/free_trial_devices/:id",to: "hotspot_sessions#destroy_free_trial_device"
post "/api/hotspot_sessions/logout_user", to: "hotspot_sessions#logout_user"
get '/api/churn_details', to: 'subscribers#churn_details'  
get  '/api/subscriber_churn_stats', to: 'subscribers#subscriber_churn_stats'
post "/api/admin/verify_withdrawal_otp", to: 'sessions#verify_withdrawal_otp'
post "/admin/verify_withdrawal_otp", to: 'sessions#verify_withdrawal_otp'

post '/api/admin/send_withdrawal_otp', to: 'sessions#send_withdrawal_otp'
post '/admin/send_withdrawal_otp', to: 'sessions#send_withdrawal_otp'

post '/api/admin_wallet_signin', to: 'sessions#admin_wallet_signin'
post '/admin_wallet_signin', to: 'sessions#admin_wallet_signin'
delete '/api/admin_wallet_signout', to: 'sessions#admin_wallet_signout'
delete '/admin_wallet_signout', to: 'sessions#admin_wallet_signout'
get '/api/currently_logged_in_admin_wallet', to: 'sessions#currently_logged_in_admin_wallet'
get '/currently_logged_in_admin_wallet', to: 'sessions#currently_logged_in_admin_wallet'
post '/api/admin/set_wallet_pin', to: 'sessions#update_wallet_pin'
post '/admin/set_wallet_pin', to: 'sessions#update_wallet_pin'
post '/api/admin/verify_wallet_pin', to: 'sessions#verify_wallet_pin'
post '/admin/verify_wallet_pin', to: 'sessions#verify_wallet_pin'



get '/api/already_paid_pppoebalance', to: 'pp_poe_mpesa_revenues#already_paid_balance'
get '/api/pending_pppoe_balance', to: 'pp_poe_mpesa_revenues#pending_pppoe_balance'
get '/api/pending_hotspot_balance', to: 'hotspot_mpesa_revenues#pending_hotspot_balance'
get '/api/already_paid_hotspotbalance', to: 'hotspot_mpesa_revenues#already_paid_balance'
post '/api/admin/withdraw', to: 'withdraw_wallet#withdraw_from_wallet'
post '/admin/withdraw', to: 'withdraw_wallet#withdraw_from_wallet'



get '/already_paid_pppoebalance', to: 'pp_poe_mpesa_revenues#already_paid_balance'
get '/pending_pppoe_balance', to: 'pp_poe_mpesa_revenues#pending_pppoe_balance'
get '/pending_hotspot_balance', to: 'hotspot_mpesa_revenues#pending_hotspot_balance'
get '/already_paid_hotspotbalance', to: 'hotspot_mpesa_revenues#already_paid_balance'



post '/api/grant_free_trial', to: 'hotspot_sessions#grant_free_trial'
post '/grant_free_trial', to: 'hotspot_sessions#grant_free_trial'

  get 'dhcp_leases', to: 'dhcp_leases#index'
    get '/api/dhcp_leases', to: 'dhcp_leases#index'


post '/api/wireguard/provision_router', to: 'wireguard#provision_router'

get '/api/allow_get_support_ticket', to: "support_tickets#allow_get_support_ticket"
get '/allow_get_support_ticket', to: "support_tickets#allow_get_support_ticket"

get '/api/allow_get_pp_poe_mpesa_revenues', to: "pp_poe_mpesa_revenues#allow_pp_poe_mpesa_revenues"
get '/allow_get_pp_poe_mpesa_revenues', to: "pp_poe_mpesa_revenues#allow_pp_poe_mpesa_revenues"

get '/api/allow_get_subscriptions', to: 'subscriptions#allow_get_subscriptions'
get '/allow_get_subscriptions', to: 'subscriptions#allow_get_subscriptions'

post '/api/change_password', to: 'sessions#change_password'
get '/api/ppoe_mpesa_revenue_summary', to: 'pp_poe_mpesa_revenues#revenue_summary'
get '/api/wireguard/check_peer', to: 'wireguard#check_peer'
get '/api/allow_get_ads', to: 'ad_settings#allow_get_ads'
get '/allow_get_ads', to: 'ad_settings#allow_get_ads'

get '/api/this_week_revenue', to: 'hotspot_mpesa_revenues#this_week_revenue'
get '/api/monthly_revenue_detail', to: 'hotspot_mpesa_revenues#monthly_revenue_detail'
get '/api/peak_hour', to: 'hotspot_mpesa_revenues#peak_hour'
get '/api/most_popular_package', to: 'hotspot_mpesa_revenues#most_popular_package'
get '/api/best_day_summary', to: 'hotspot_mpesa_revenues#best_day_summary'
get '/api/top_hotspot_users', to: 'hotspot_mpesa_revenues#top_customers'
get '/api/get_ad_settings_by_id', to: 'ad_settings#get_ad_settings_by_id'
get '/get_ad_settings_by_id', to: 'ad_settings#get_ad_settings_by_id'

post '/api/disconnect_user', to: 'hotspot_vouchers#logout_user'
get '/api/hotspot_page_data', to: 'hotspot_page#data'
post '/api/receipt_number_status', to: 'hotspot_vouchers#receipt_number_status'
post 'mpesa_transactionstatus_result', to: 'hotspot_vouchers#transaction_status_result'
post 'mpesa_transactionstatus_timeout', to: 'hotspot_vouchers#transaction_status_timeout'

get '/api/get_hotspot_and_dial_plan', to: 'hotspot_and_dial_plans#get_current_hotspot_and_dial_plan'  
get '/get_hotspot_and_dial_plan', to: 'hotspot_and_dial_plans#get_current_hotspot_and_dial_plan'
post '/api/login_with_receipt_number', to: 'hotspot_vouchers#login_with_receipt_number'

get '/api/get_invoice', to: 'invoices#get_invoice'
get '/api/get_subscriber_details_by_invoice', to: 'subscriber_invoices#get_subscriber_details_by_invoice_id'
get '/api/hotspot_traffic', to: 'hotspot_vouchers#hotspot_traffic'
get '/api/router_timezone', to: 'router_info#get_router_timezone'
post '/api/query_status', to: 'hotspot_vouchers#stk_push_status'
post '/api/payment_and_connected_status', to: 'hotspot_vouchers#payment_and_conected_status'
post '/disburse_funds_results_timeout', to: 'disburse_payment#disburse_funds_results_timeout'

post '/disburse_funds_results', to: 'disburse_payment#disburse_funds_results'

post '/api/disburse_funds', to: 'disburse_payment#disburse_funds'

get '/api/allow_get_hotspot_customization', to: 'hotspot_customizations#allow_get_hotspot_customization'
get '/allow_get_hotspot_customization', to: 'hotspot_customizations#allow_get_hotspot_customization'

patch '/api/hotspot_locations/:id', to: 'template_locations#update'
patch '/api/update_onu_location/:id', to: 'onus#update_location'
  get '/api/unpaid_invoices_amount', to: 'invoices#unpaid_invoices_amount'
    get '/unpaid_invoices_amount', to: 'invoices#unpaid_invoices_amount'
  post '/api/send_ticket', to: 'support_tickets#send_ticket'
  post '/send_ticket', to: 'support_tickets#send_ticket'
  get '/api/daily_revenue', to: 'hotspot_mpesa_revenues#daily_revenue'
    get '/api/revenue_summary', to: 'hotspot_mpesa_revenues#revenue_summary'
    get '/api/revenue_by_date_range', to: 'hotspot_mpesa_revenues#revenue_by_date_range'
get '/api/this_month_revenue', to: 'hotspot_mpesa_revenues#this_month_revenue'
get '/api/this_year_revenue', to: 'hotspot_mpesa_revenues#this_year_revenue'
get '/this_month_revenue', to: 'hotspot_mpesa_revenues#this_month_revenue'

get '/api/todays_revenue', to: 'hotspot_mpesa_revenues#todays_revenue'
get '/todays_revenue', to: 'hotspot_mpesa_revenues#todays_revenue'
get "/api/yesterdays_revenue", to: "hotspot_mpesa_revenues#yesterdays_revenue"
get "/yesterdays_revenue", to: "hotspot_mpesa_revenues#yesterdays_revenue"



post '/api/send_voucher', to: 'hotspot_vouchers#send_voucher_to_phone_number'
#  post 'hotspot_payment_url', to: 'confirm_payment#check_payment_status'


post 'validation_url', to: 'confirm_payment#validation_url'
post 'confirmation_url', to: 'hotspot_vouchers#check_payment_status'
post "sasapay_payments", to: 'hotspot_vouchers#check_payment_status'

post '/api/register_urls', to: 'register_urls#register_url'
get '/total_ad_clicks', to: 'ads#total_ad_clicks'
get '/api/total_ad_clicks', to: 'ads#total_ad_clicks'
get '/total_ad_impressions', to: 'ads#total_ad_impressions'
get '/api/total_ad_impressions', to: 'ads#total_ad_impressions'
post '/api/track_ad_event', to: 'ads#track_ad_event'
post '/track_ad_event', to: 'ads#track_ad_event'

get '/api/number_of_ads', to: 'ads#number_of_ads'
get '/number_of_ads', to: 'ads#number_of_ads'

get '/api/device_count', to: 'onus#device_count'
get '/device_count', to: 'onus#device_count'
post '/api/technicians_signup', to: 'technicians#signup'
post 'api/technicians_signin', to: 'technicians#signin'



post '/technicians_signup', to: 'technicians#signup'
post '/technicians_signin', to: 'technicians#signin'
post '/api/hotspot_upload', to: 'hotspot_settings#upload_hotspot_file'

post '/api/change_dhcp_server_settings/:id', to: 'onus#change_dhcp_server_settings'
post "/api/reboot_device/:id", to: "onus#reboot"

post '/api/change_wireless_lan1/:id', to: 'onus#change_wireless_lan1'
get '/api/get_device/:id', to: 'onus#get_device_id'
post '/api/refresh_device/:id', to: 'onus#refresh_devices'
get '/api/get_subscriber_by_id', to: 'subscribers#get_subscriber_by_id'
get '/api/high_priority_tickets', to: 'support_tickets#high_priority_tickets'
get '/high_priority_tickets', to: 'support_tickets#high_priority_tickets'
get '/api/solved_tickets', to: 'support_tickets#solved_tickets'
get '/solved_tickets', to: 'support_tickets#solved_tickets'
get '/api/open_tickets', to: 'support_tickets#open_tickets'
get '/open_tickets', to: 'support_tickets#open_tickets'

get '/total_tickets', to: 'support_tickets#total_tickets'

get '/api/total_tickets', to: 'support_tickets#total_tickets'
get '/api/check_session', to: 'hotspot_subscriptions#check_session'
post '/make_subscription_payment', to: 'subscription_payment#make_subscription_payment'

get '/api/subscribers_offline', to: 'subscribers#subscribers_offline'
post '/api/make_subscription_payment', to: 'subscription_payment#make_subscription_payment'
post '/api/delete_radcheck', to: 'subscriptions#delete_radcheck'
get '/api/get_total_bandwidth_and_online_users', to: 'subscriptions#get_total_bandwidth_and_online_users'
get '/get_total_bandwidth_and_online_users', to: 'subscriptions#get_total_bandwidth_and_online_users'

get '/api/get_active_pppoe_users', to: 'subscriptions#get_active_pppoe_users'
get '/api/get_total_active_pppoe_users', to: 'subscriptions#get_total_active_pppoe_users'
get '/get_total_active_pppoe_users', to: 'subscriptions#get_total_active_pppoe_users'

get '/get_active_pppoe_users', to: 'subscriptions#get_active_pppoe_users'
get '/api/trafic_stats', to: 'router_info#trafic_stats'
get '/api/get_router_interface', to: 'router_info#get_router_interface'
get '/api/allow_get_subscriber_settings', to: 'subscriber_settings#get_allow_subcriber_setting'
get '/allow_get_subscriber_settings', to: 'subscriber_settings#get_allow_subcriber_setting'

get '/api/get_qr_code', to: 'qr_codes#make_qr_code'
get '/get_qr_code', to: 'qr_codes#make_qr_code'

post '/api/customer-logout', to: 'customer_portals#customer_logout'
post '/customer-logout', to: 'customer_portals#customer_logout'

post '/api/customer-login', to: 'customer_portals#customer_login'
post '/customer-login', to: 'customer_portals#customer_login'

get '/api/current_customer', to: 'customer_portals#currently_logged_in_customer'
get '/current_customer', to: 'customer_portals#currently_logged_in_customer'

get '/devices', to: 'acs_testing#index'
  post '/api/send_bulk_sms', to: 'send_bulk_sms#send_sms'
  post '/api/wireguard/generate_wireguard_app_config', to: 'wireguard#generate_wireguard_app_config'
    post '/api/save_fcm_token', to: 'sessions#create_fcm_token'

 post '/save_fcm_token', to: 'sessions#create_fcm_token'
get '/api/registration_stats', to: 'subscribers#registration_stats'
get '/registration_stats', to: 'subscribers#registration_stats'
get '/get_ips', to: 'subscriptions#get_ips'
patch '/api/pppoe_plans', to: 'pp_poe_plans#update'
get '/api/pppoe_plans', to: 'pp_poe_plans#index'
get '/pppoe_plans', to: 'pp_poe_plans#index'
get '/get_current_pppoe_plan', to: 'pp_poe_plans#get_current_plan'
get '/api/get_current_pppoe_plan', to: 'pp_poe_plans#get_current_plan'
get '/api/allow_get_current_pppoe_plan', to: 'pp_poe_plans#allow_get_current_plan'
get '/allow_get_current_pppoe_plan', to: 'pp_poe_plans#allow_get_current_plan'

get '/get_current_hotspot_plan', to: 'hotspot_plans#get_current_hotspot_plan'
get '/api/get_current_hotspot_plan', to: 'hotspot_plans#get_current_hotspot_plan'
get '/api/allow_get_current_hotspot_plan', to: 'hotspot_plans#allow_get_current_hotspot_plan'
get '/allow_get_current_hotspot_plan', to: 'hotspot_plans#allow_get_current_hotspot_plan'


get '/api/hotspot_plans', to: 'hotspot_plans#index'

get '/hotspot_plans', to: 'hotspot_plans#index'
delete '/api/hotspot_plans/:id', to: 'hotspot_plans#destroy'


post '/api/setup_google_authenticator', to: 'sessions#setup_google_authenticator'
post '/setup_google_authenticator', to: 'sessions#setup_google_authenticator'
post '/api/verify_totp', to: 'sessions#verify_totp'
post '/verify_totp', to: 'sessions#verify_totp'
patch '/pppoe_plans', to: 'pp_poe_plans#update'
post '/api/pppoe_plans/', to: 'pp_poe_plans#create'
post '/api/hotspot_plans/', to: 'hotspot_plans#create'
post '/hotspot_plans/', to: 'hotspot_plans#create'

post '/pppoe_plans', to: 'pp_poe_plans#create'
delete '/api/pppoe_plans/:id', to: 'pp_poe_plans#destroy'


get '/api/get_ips', to: 'subscriptions#get_ips'
get '/api/last_seen', to: 'subscriptions#last_seen'
get '/last_seen', to: 'subscriptions#last_seen'
post '/api/block_service', to: 'subscriptions#block_service'
post '/api/unbock_service', to: 'subscriptions#unbock_service'
post '/block_service', to: 'subscriptions#block_service'
get '/api/pppoe_stats', to: 'subscriptions#pppoe_stats'
get '/pppoe_stats', to: 'subscriptions#pppoe_stats'
post '/api/send_sms', to: 'send_sms#send_sms'
post '/api/reboot_router', to: 'system_metrics#reboot_router'
post '/reboot_router', to: 'system_metrics#reboot_router'
get '/api/wireguard/generate_config', to: 'wireguard#generate_config'
post '/api/wireguard/generate_config', to: 'wireguard#generate_config'
post '/wireguard/generate_config', to: 'wireguard#generate_config'



get '/wireguard/generate_config', to: 'wireguard#generate_config'
  get '/api/service_status', to: 'system_metrics#check_services'
  get '/service_status', to: 'system_metrics#check_services'
  
  post '/restart_service', to: 'system_metrics#restart_service'
  post '/api/restart_service', to: 'system_metrics#restart_service'

post '/api/radius_settings', to: 'radius_settings#create_nas_settings'
post '/radius_settings', to: 'radius_settings#create_nas_settings'

get '/radius_settings', to: 'radius_settings#index'
get '/api/radius_settings', to: 'radius_settings#index'


get '/api/system_status', to: 'system_metrics#system_status'
get '/system_status', to: 'system_metrics#system_status'


post '/api/mpesa/', to: 'hotspot_mpesa_settings#customer_mpesa_stk_payments'
post '/mpesa/', to: 'hotspot_mpesa_settings#customer_mpesa_stk_payments'
get 'api/get_mpesa_settings', to: 'hotspot_mpesa_settings#get_mpesa_settings'
get '/get_mpesa_settings', to: 'hotspot_mpesa_settings#get_mpesa_settings'
post '/customer_mpesa_stk_payments', to: 'hotspot_mpesa_settings#customer_mpesa_stk_payments'
post '/api/customer_mpesa_stk_payments', to: 'hotspot_mpesa_settings#customer_mpesa_stk_payments'
# get '/api/allow_get_hotspot_setting', to: 'hotspot_settings#allow_get_hotspot_setting'
# get '/allow_get_hotspot_setting', to: 'hotspot_settings#allow_get_hotspot_setting'
get '/api/saved_hotspot_mpesa_settings', to: 'hotspot_mpesa_settings#saved_hotspot_mpesa_settings'
get '/saved_hotspot_mpesa_settings', to: 'hotspot_mpesa_settings#saved_hotspot_mpesa_settings'
get '/api/current_plan', to: 'system_admins#current_plan'
get '/current_plan', to: 'system_admins#current_plan'
get '/api/current_hotspot_plan', to: 'system_admins#current_hotspot_plan'
get '/current_hotspot_plan', to: 'system_admins#current_hotspot_plan'
 

patch '/api/update_client/:id', to: 'system_admins#update_client'
patch '/update_client/:id', to: 'system_admins#update_client'


post '/api/make_payment', to: 'hotspot_vouchers#make_payment'
post '/make_payment', to: 'hotspot_vouchers#make_payment'

get '/api/expired_vouchers', to: 'hotspot_vouchers#expired_vouchers'
get '/expired_vouchers', to: 'hotspot_vouchers#expired_vouchers'

get '/api/active_vouchers', to: 'hotspot_vouchers#active_vouchers'
get '/active_vouchers', to: 'hotspot_vouchers#active_vouchers'

get '/total_subscribers', to: 'subscribers#total_subscribers'
get '/api/total_subscribers', to: 'subscribers#total_subscribers'

get '/api/saved_sms_settings', to: 'sms_settings#saved_sms_settings'
get '/saved_sms_settings', to: 'sms_settings#saved_sms_settings'


get '/get_hotspot_settings', to: 'hotspot_settings#get_hotspot_setting'
get '/api/get_hotspot_settings', to: 'hotspot_settings#get_hotspot_setting'
get '/api/allow_get_hotspot_packages', to: 'hotspot_packages#allow_get_hotspot_packages'
get '/allow_get_hotspot_packages', to: 'hotspot_packages#allow_get_hotspot_packages'

get '/get_active_hotspot_users', to: 'hotspot_subscriptions#get_active_hotspot_users'

get '/api/get_active_hotspot_users', to: 'hotspot_subscriptions#get_active_hotspot_users'
get '/allow_get_hotspot_templates', to: 'hotspot_templates#allow_get_hotspot_templates'
get '/api/allow_get_hotspot_templates', to: 'hotspot_templates#allow_get_hotspot_templates'



get '/api/get_router_logs', to: 'router_info#get_router_logs'

get '/api/router_info', to: 'router_info#router_info'
post '/login_with_hotspot_voucher', to: 'hotspot_vouchers#login_with_hotspot_voucher'
post '/api/login_with_hotspot_voucher', to: 'hotspot_vouchers#login_with_hotspot_voucher'


get '/router_info', to: 'router_info#router_info'
delete '/api/delete_user/:id', to: 'user_invite#delete_user'
delete '/delete_user/:id', to: 'user_invite#delete_user'

get '/get_all_admins', to: 'user_invite#get_all_admins'
get '/api/get_all_admins', to: 'user_invite#get_all_admins'
post '/invite_client', to: 'user_invite#invite_users'
patch '/update_user_admins/:id', to: 'user_invite#update'
patch '/api/update_user_admins/:id', to: 'user_invite#update'

patch '/api/update_client/:id', to: 'user_invite#update'

post '/api/invite_client', to: 'user_invite#invite_users'
get '/api/allow_get_admin_settings', to: 'admin_settings#allow_get_admin_settings'
get '/allow_get_admin_settings', to: 'admin_settings#allow_get_admin_settings'
get '/get_all_clients', to: 'accounts#index'
get '/api/get_all_clients', to: 'accounts#index'
patch '/api/update_ticket/:id', to: 'support_tickets#update'
patch '/update_ticket/:id', to: 'support_tickets#update'
post '/api/create_ticket', to: 'support_tickets#create'
post '/create_ticket', to: 'support_tickets#create'
get '/api/get_tickets', to: 'support_tickets#index'
get '/get_tickets', to: 'support_tickets#index'
get '/api/allow_get_ticket_settings', to: 'ticket_settings#allow_get_ticket_settings'
get '/allow_get_ticket_settings', to: 'ticket_settings#allow_get_ticket_settings'
get '/get_sms_balance', to: 'sms#get_the_sms_balance'
get '/api/get_sms_balance', to: 'sms#get_the_sms_balance'
get '/api/router_settings', to: 'router_settings#index'
post '/api/router_settings', to: 'router_settings#create'
post '/router_settings', to: 'router_settings#create'
get '/api/allow_get_router_settings', to: 'router_settings#allow_get_router_settings'
get '/allow_get_router_settings', to: 'router_settings#allow_get_router_settings'
get '/get_general_settings', to: "subscribers#get_general_settings"
get '/api/get_general_settings', to: "subscribers#get_general_settings"
get '/subscribers', to: "subscribers#index"
post '/api/subscribers/import', to: "subscribers#import"
post '/subscribers/import', to: "subscribers#import"
get '/api/subscribers', to: "subscribers#index"
post '/api/import_subscribers', to: "subscribers#import"
post '/import_subscribers', to: "subscribers#import"


post '/subscriber', to: "subscribers#create"
post '/api/subscriber', to: "subscribers#create"
patch '/update_subscriber/:id', to: 'subscribers#update'
patch '/api/update_subscriber/:id', to: 'subscribers#update'
delete '/delete_subscriber/:id', to: 'subscribers#destroy'
delete '/api/delete_subscriber/:id', to: 'subscribers#destroy'
post '/update_general_settings', to: "subscribers#update_general_settings"
post '/api/update_general_settings', to: "subscribers#update_general_settings"
patch 'update_hotspot_package/:id', to: 'hotspot_packages#update'
patch '/api/update_hotspot_package/:id', to: 'hotspot_packages#update'
delete 'delete_hotspot_package/:id', to: 'hotspot_packages#delete'
delete '/api/delete_hotspot_package/:id', to: 'hotspot_packages#delete'

get '/current_system_admin', to: 'system_admins#current_system_admin_controller_of_networks'
get '/api/current_system_admin', to: 'system_admins#current_system_admin_controller_of_networks'
get '/get_system_admin_settings', to: 'system_admins#get_system_admin_settings'
get '/api/get_system_admin_settings', to: 'system_admins#get_system_admin_settings'
post '/create_system_admin_settings', to: 'system_admins#create_system_admin_settings'
post '/api/create_system_admin_settings', to: 'system_admins#create_system_admin_settings'
post '/webauthn/verify-system-admin', to: 'system_admins#verify_webauthn_system_admin'
post '/api/webauthn/verify-system-admin', to: 'system_admins#verify_webauthn_system_admin'
post '/webauthn/register_system_admin', to: 'system_admins#register_webauthn_system_admin'
post '/api/webauthn/register_system_admin', to: 'system_admins#register_webauthn_system_admin'


post '/otp-verification', to: 'system_admins#verify_otp'
post '/api/otp-verification', to: 'system_admins#verify_otp'
post '/system-admin-login', to: 'system_admins#login'
post '/api/system-admin-login', to: 'system_admins#login'
get '/phone_number_verified', to: 'system_admins#check_sms_already_verified'
post '/verify_otp_email', to: 'system_admins#verify_otp_email'
post '/api/verify_otp_email', to: 'system_admins#verify_otp_email'
get '/email_verified', to: 'system_admins#check_email_already_verified'
get '/api/email_verified', to: 'system_admins#check_email_already_verified'
get '/api/phone_number_verified', to: 'system_admins#check_sms_already_verified'
delete '/logout_system_admin', to: 'system_admins#logout'
delete '/api/logout_system_admin', to: 'system_admins#logout'

post '/webauthn/register_webauthn_system_admin', to: 'system_admins#register_webauthn_system_admin'
post '/api/webauthn/register_webauthn_system_admin', to: 'system_admins#register_webauthn_system_admin'

post '/webauthn/create_webauthn_system_admin', to: 'system_admins#create_webauthn_system_admin'
post '/api/webauthn/create_webauthn_system_admin', to: 'system_admins#create_webauthn_system_admin'
post '/webauthn/authenticate_webauthn_login_system_admin', to: 'system_admins#authenticate_webauthn_login_system_admin'
post '/api/webauthn/authenticate_webauthn_login_system_admin', to: 'system_admins#authenticate_webauthn_login_system_admin'
post '/webauthn/verify_webauthn_login_system_admin', to: 'system_admins#verify_webauthn_login_system_admin'
post '/api/webauthn/verify_webauthn_login_system_admin', to: 'system_admins#verify_webauthn_login_system_admin'

post '/invite_client_super_admins', to: 'system_admins#invite_company_super_admins'
post '/api/invite_client_super_admins', to: 'system_admins#invite_company_super_admins'

get '/api/get_passkey_credentials_system_admin', to: 'system_admins#get_passkey_credentials_system_admin'

get '/get_passkey_credentials_system_admin', to: 'system_admins#get_passkey_credentials_system_admin'

post '/zone', to: "zones#create"
post '/api/zone', to: "zones#create"
get '/zones', to: 'zones#index'
get '/api/zones', to: 'zones#index'
patch '/update_zone/:id', to: 'zones#update'
patch '/api/update_zone/:id', to: 'zones#update'
delete '/delete_zone/:id', to: 'zones#delete'

delete '/api/delete_zone/:id', to: 'zones#delete'


post '/create_router', to: "nas_routers#create"
post '/api/create_router', to: "nas_routers#create"

get '/router_ping_response', to: 'nas_routers#router_ping_response'
get '/api/router_ping_response', to: 'nas_routers#router_ping_response'


patch '/update_router/:id', to: "nas_routers#update"
patch '/api/update_router/:id', to: "nas_routers#update"
get '/routers', to: 'nas_routers#index' 
get '/api/routers', to: 'nas_routers#index'
delete '/delete_router/:id', to: 'nas_routers#delete'
delete '/api/delete_router/:id', to: 'nas_routers#delete'

post '/company_settings', to: 'company_settings#create'
post '/api/company_settings', to: 'company_settings#create'
get '/get_company_settings', to: 'company_settings#index'
get '/api/get_company_settings', to: 'company_settings#index'
get '/allow_get_company_settings', to: 'company_settings#allow_get_company_settings'
get '/api/allow_get_company_settings', to: 'company_settings#allow_get_company_settings'

post '/hotspot_trial', to: 'hotspot_trial#create'
post '/api/hotspot_trial', to: 'hotspot_trial#create'


  get '/mikrotik_live', to: "mikrotik_live#mikrotik"
  get '/api/mikrotik_live', to: "mikrotik_live#mikrotik"

  # get "up" => "rails/health#show", as: :rails_health_check
  get '/up', to: 'health#up'
  # Defines the root path route ("/")
  # root "posts#index"

post "/password_reset", to: "password_resets#reset_password_confirmation"
post "/api/password_reset", to: "password_resets#reset_password_confirmation"
post "/password/reset", to: "password_resets#create"
post "/api/password/reset", to: "password_resets#create"


get '/auth/auth0/callback', to: 'auth0#callback'
get '/auth/failure', to: 'auth0#failure'


get '/api/allow_get_packages' , to: "packages#allow_get_packages"
get '/allow_get_packages' , to: "packages#allow_get_packages"

get '/packages' , to: "packages#index"
get '/api/packages' , to: "packages#index"
post '/create_package', to: 'packages#create'
post '/api/create_package', to: 'packages#create'
get '/get_package', to: 'packages#index'
get '/api/get_package', to: 'packages#index'
get '/create_package/:id', to: 'packages#show'
get '/api/create_package/:id', to: 'packages#show'
patch '/update_package/:id', to: 'packages#update'
patch '/api/update_package/:id', to: 'packages#update'
delete '/package/:id',  to: 'packages#delete'
delete '/api/package/:id',  to: 'packages#delete'



get '/csrf_token', to: 'csrf_tokens#new'


get "/me", to: "users#profile"
get "/api/me", to: "users#profile"
get '/get_passkey_credentials', to: 'sessions#get_passkey_credentials'
get '/api/get_passkey_credentials', to: 'sessions#get_passkey_credentials'


post '/update_profile', to: "sessions#update_admin"
post '/api/update_profile', to: "sessions#update_admin"
get "/password/reset/edit", to: "password_resets#edit"
get "/api/password/reset/edit", to: "password_resets#edit"
patch "password/reset/edit", to: "password_resets#update"
patch "/api/password/reset/edit", to: "password_resets#update"
  post '/api/sign_in' , to: 'sessions#signin'
  post '/sign_in' , to: 'sessions#signin'

  post '/api/sign_up', to: 'users#create_users' 
  delete '/api/logout', to: 'sessions#destroy'
  delete '/api/logout', to: 'sessions#destroy'
  delete '/logout', to: 'sessions#destroy'
  delete '/api/logout', to: 'sessions#destroy'

  post '/webauthn/authenticate', to: 'sessions#authenticate_webauthn'
  post '/api/webauthn/authenticate', to: 'sessions#authenticate_webauthn'
  post '/webauthn/verify', to: 'sessions#verify_webauthn'
  post '/api/webauthn/verify', to: 'sessions#verify_webauthn'


post '/webauthn/register', to: 'sessions#register_webauthn'
post '/api/webauthn/register', to: 'sessions#register_webauthn'

post '/webauthn/create', to: 'sessions#create_webauthn'
post '/api/webauthn/create', to: 'sessions#create_webauthn'
delete '/delete_passkey', to: 'sessions#delete_webauthn'
delete '/api/delete_passkey', to: 'sessions#delete_webauthn'


  
  get '/currently_logged_in_user', to: 'sessions#currently_logged_in_user'
  get '/api/currently_logged_in_user', to: 'sessions#currently_logged_in_user'








#   {
#   "address": "any",
#   "arp-ping": "any",
#   "as-value": "any",
#   "count": "any",
#   "do-not-fragment": "any",
#   "dscp": "any",
#   "interface": "any",
#   "interval": "any",
#   "size": "any",
#   "src-address": "any",
#   "ttl": "any",
#   "vrf": "any",
#   "without-paging": "any",
#   ".proplist": "any",
#   ".query": "array"
# }




end
