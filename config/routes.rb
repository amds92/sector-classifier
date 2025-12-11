Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      get "health", to: "health#show"
      post "classify", to: "classifications#create"
      post "semantic_search", to: "semantic_search#create"
    end
  end

  namespace :admin do
    get "/", to: "dashboard#index", as: :dashboard
    post "imports/industries", to: "imports#create"
    resources :projects do
      resources :api_keys, only: %i[index create update destroy]
      resources :industries, controller: "project_industries", only: %i[index create destroy]
    end
    resources :industries
    resources :classification_requests, only: [:index]
  end
end
