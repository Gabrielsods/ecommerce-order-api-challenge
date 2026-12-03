Rails.application.routes.draw do
  resources :orders, only: [ :index, :show, :create ] do
    member do
      patch :cancel
    end
  end
end
