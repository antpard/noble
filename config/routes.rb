Rails.application.routes.draw do
  scope "(:locale)", locale: /en|es/ do
  resource :session
  resources :passwords, param: :token
  resources :users, only: %i[new create]
  get "account", to: "account#show", as: :account
  get "account/edit", to: "account#edit", as: :edit_account
  patch "account", to: "account#update"
  get "account/password/edit", to: "passwords#edit_authenticated", as: :edit_account_password
  patch "account/password", to: "passwords#update_authenticated", as: :account_password
  get "account/sessions", to: "account#sessions", as: :account_sessions
  delete "account/sessions/others", to: "account#destroy_other_sessions", as: :account_other_sessions
  delete "account/sessions/:id", to: "account#destroy_session", as: :account_session
  get "admin", to: "admin/dashboard#show", as: :admin
  namespace :admin do
    resources :wines, except: :destroy do
      member do
        patch :toggle_visibility
        patch :stock
      end
      collection { patch :bulk_update }
    end
    resources :journal_articles, except: :show
    resources :orders, only: %i[index show] do
      member { patch :update_status }
    end
    resources :audit_events, only: :index
  end
  root "storefront#home"
  get "wines", to: "storefront#index", as: :wines
  get "wines/:id", to: "wines#show", as: :wine
  get "journal", to: "journal#index", as: :journal
  get "journal/:id", to: "journal#show", as: :journal_article
  get "cart", to: "cart#show", as: :cart
  post "cart/items", to: "cart#add", as: :cart_items
  patch "cart/items/:id", to: "cart#update", as: :cart_item
  delete "cart/items/:id", to: "cart#remove"
  get "checkout", to: "checkout#show", as: :checkout
  post "checkout", to: "checkout#create"
  post "stripe/webhooks", to: "stripe_webhooks#create", as: :stripe_webhooks
  get "orders/lookup", to: "orders#lookup", as: :order_lookup
  post "orders/:id/payment-attempt", to: "orders#payment_attempt", as: :order_payment_attempt
  get "orders/:id/confirmation", to: "orders#confirmation", as: :order_confirmation
  get "robots.txt", to: "seo#robots", as: :robots, defaults: { format: :text }
  get "sitemap.xml", to: "seo#sitemap", as: :sitemap, defaults: { format: :xml }
  get "internal/funnel", to: "internal/funnel#show", as: :internal_funnel

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

    # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
    # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
    # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

    # Defines the root path route ("/")
    # root "posts#index"
  end
end
