Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      resources :coupons, only: [ :index, :show, :create, :update, :destroy ]
    end
  end

  # Health check
  get "up" => "rails/health#show", as: :rails_health_check
end
