Rails.application.routes.draw do
  # Authentication
  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"

  # Webhooks
  post "webhooks/disputes", to: "webhooks#disputes"

  # Main application
  root "disputes#index"

  resources :disputes, only: [ :index, :show, :update ] do
    member do
      post :add_evidence
    end
  end

  resources :reports, only: [ :index ] do
    collection do
      get :daily_volume
      get :resolution_time
    end
  end

  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  # PWA files
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
end
