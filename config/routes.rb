Rails.application.routes.draw do
  root "storefront#home"
  get "wines", to: "storefront#index", as: :wines
  get "wines/:id", to: "wines#show", as: :wine
  get "cart", to: "cart#show", as: :cart
  post "cart/items", to: "cart#add", as: :cart_items
  patch "cart/items/:id", to: "cart#update", as: :cart_item
  delete "cart/items/:id", to: "cart#remove"
  get "checkout", to: "checkout#show", as: :checkout
  post "checkout", to: "checkout#create"
  get "orders/lookup", to: "orders#lookup", as: :order_lookup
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
