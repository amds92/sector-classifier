Rails.application.routes.draw do
  # Landing page
  root to: redirect('/index.html')
  
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
  
  # Devise routes for user authentication (web interface)
  devise_for :users, skip: [:registrations], controllers: {
    sessions: 'users/sessions'
  }

  # API Authentication routes (JSON only)
  namespace :auth, defaults: { format: :json } do
    # Sessions (login/logout)
    post 'login', to: 'sessions#create'
    delete 'logout', to: 'sessions#destroy'
    post 'verify_otp', to: 'sessions#verify_otp'
    
    # Two-factor authentication
    get 'two_factor/setup', to: 'two_factor#show'
    post 'two_factor/enable', to: 'two_factor#enable'
    post 'two_factor/disable', to: 'two_factor#disable'
    post 'two_factor/regenerate_backup_codes', to: 'two_factor#regenerate_backup_codes'
  end

  # B2B Lead capture (public endpoint)
  resources :b2b_leads, only: [:create]
  
  # API Documentation (Swagger UI)
  mount Rswag::Ui::Engine => '/api-docs' if defined?(Rswag::Ui)
  mount Rswag::Api::Engine => '/api-docs' if defined?(Rswag::Api)

  namespace :api do
    namespace :v1 do
      get "health", to: "health#show"
      post "classify", to: "classifications#create"
      post "semantic_search", to: "semantic_search#create"
      
      # Async job status endpoint
      resources :jobs, only: [:show]
    end
  end

  namespace :admin do
    get "/", to: "dashboard#index", as: :dashboard
    post "imports/industries", to: "imports#create"
    
    # Settings
    resource :settings, only: [] do
      get :security
      post :enforce_2fa_for_role
      post :enforce_2fa_globally
      post :remove_2fa_enforcement
    end
    
    # User management
    resources :users do
      member do
        post :toggle_active
        post :regenerate_api_token
      end
    end
    
    # Two-factor authentication management (nested under users)
    resources :users, only: [] do
      member do
        get 'two_factor/setup', to: 'two_factor#setup', as: :setup_two_factor
        post 'two_factor/enable', to: 'two_factor#enable', as: :enable_two_factor
        post 'two_factor/resend_qr', to: 'two_factor#resend_qr', as: :resend_qr_two_factor
        delete 'two_factor', to: 'two_factor#destroy', as: :two_factor
        post 'two_factor/enforce', to: 'two_factor#enforce', as: :enforce_two_factor
      end
    end
    
    resources :projects do
      member do
        post :regenerate_webhook_secret
      end
      resources :api_keys, only: %i[index create update destroy]
      resources :industries, controller: "project_industries", only: %i[index create destroy]
    end
    resources :industries
    resources :classification_requests, only: [:index] do
      member do
        post :retry_processing
        post :redeliver_webhook
      end
    end
    
    # B2B Leads management
    resources :b2b_leads, only: [:index, :show, :edit, :update, :destroy]
  end
end
