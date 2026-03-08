Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      resources :coupons, only: [ :index, :show, :create, :update, :destroy ]

      post "applicable-coupons", to: "coupons#applicable_coupons"
      post "apply-coupon/:id", to: "coupons#apply_coupon"
    end
  end

  # Health check
  get "up" => "rails/health#show", as: :rails_health_check
end
