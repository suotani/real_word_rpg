Rails.application.routes.draw do

  root to: "dashboard#index"

  namespace :api do
    namespace :batches do
      post 'virtual_purchase',          to: 'virtual_purchases#create'
      post 'market_price_fluctuation',  to: 'market_price_fluctuations#create'
      post 'baito_batch',               to: 'baito_batches#create'
      post 'fx_trade',                  to: 'fx_trades#create'
    end
  end

  devise_for :users, controllers: {
    sessions:      'users/sessions',
    registrations: 'users/registrations'
  }
  
  # ダッシュボードルート
  get 'dashboard', to: 'dashboard#index'

  resources :charactors, only: [:index, :show, :create] do
    resources :charactor_tickets
    resources :tickets
  end
  resources :experience_logs, only: [:create]
  resources :experiences
  resources :shops, only: [:index, :create]

  namespace :htmladmin do
    root to: "managed_htmls#index"
    resources :sources, only: [:edit, :update]
    resources :managed_htmls
  end

  namespace :admin do
    root to: 'resources#models'
    resource :fx_bot_setting, only: [:show]
    patch 'fx_bot_setting/:id', to: 'fx_bot_settings#update', as: :update_fx_bot_setting
    get 'fx_trade_logs/export', to: 'fx_bot_settings#export_trade_logs', as: :export_fx_trade_logs
    post 'batches/market_price_fluctuation', to: 'batches#market_price_fluctuation', as: :batch_market_price_fluctuation
    resources :stock_screening_runs, only: [:index, :show, :create] do
      post :refresh_prices, on: :member
      patch :update_checks, on: :member
    end
    post 'stock_screening_runs/:id/candidates/:code/register_holding',
         to: 'stock_screening_runs#register_holding', as: :register_holding
    resources :stock_holdings, only: [:index, :update, :destroy] do
      post :refresh_prices, on: :collection
    end
    resources :wholesale_stocks, only: [:index, :new, :create, :edit, :update, :destroy] do
      collection do
        get  :export
        post :import
      end
    end
    resources :wholesale_item_requests, only: [:index] do
      post :reject, on: :member
    end
    resource  :impersonation,    only: [:create, :destroy]
    resources :equipment_pixel_arts, only: [:index, :edit, :update]
    get    'resources/:model_name/new',      to: 'resources#new',     as: :new_resource_record
    post   'resources/:model_name',          to: 'resources#create',  as: :resource_records
    get    'resources/:model_name/:id/edit', to: 'resources#edit',    as: :edit_resource_record
    patch  'resources/:model_name/:id',      to: 'resources#update'
    put    'resources/:model_name/:id',      to: 'resources#update'
    delete 'resources/:model_name/:id',      to: 'resources#destroy'
    get    'resources/:model_name/:id',      to: 'resources#show',    as: :resource_record
    get    'resources/:model_name',          to: 'resources#index',   as: :resource_record_list
  end

  namespace :store do
    root to: "dashboard#index"
    get 'dashboard', to: 'dashboard#index'
    resources :towns, only: [:index, :new, :create] do
      get  'join_request', on: :collection
      get  'select',       on: :collection
      post 'join',         on: :collection
      post 'switch',       on: :collection
      get  'market',       on: :member
    end
    resources :wholesale_item_requests, only: [:new, :create]
    resources :stores, only: [:index, :show, :new, :create, :edit, :update] do
      resources :stocks, only: [:index, :create, :show, :edit, :update, :destroy] do
        member do
          get  :list
          post :list
          post :unlist
        end
        collection do
          get  :bulk_new
          get  :bulk_confirm
          post :bulk_create
        end
      end
      resources :recipes, only: [:index, :new, :create, :destroy] do
        post 'craft', on: :member
      end
      resources :baitos, only: [:index, :new, :create, :edit, :update, :destroy] do
        post 'toggle', on: :member
      end
      get    'employee', to: 'employees#index',   as: :employee
      post   'employee', to: 'employees#create'
      delete 'employee', to: 'employees#destroy'
    end
    get 'guide',           to: 'guide#index'
    get 'shopping_street', to: 'shopping_street#index'
    resources :sales_logs, only: [:index]
    resource  :bank, only: [:show] do
      post :borrow
      post :repay
    end
    resources :credit_benefits, only: [:index] do
      post :redeem, on: :member
    end
    resource  :virtual_customer_batch, only: [:show, :create]
    resource  :baito_batch, only: [:show, :create]
    resources :adventurers, only: [:index, :new, :create, :show] do
      resources :adventurer_equipments, only: [:index], path: 'equipments' do
        collection do
          post :purchase
          post :craft
        end
        post :equip, on: :member
      end
      resources :stage_challenges, only: [:create]
      resources :adventurer_expeditions, only: [:index], path: 'expeditions'
    end
    resources :item_sub_categories, only: [:index, :new, :create] do
      post :import_master, on: :collection
    end
    resources :item_categories,     only: [:index, :new, :create, :edit, :update, :destroy]
    resources :buisiness_times,     only: [:index]
    resources :store_categories,    only: [:index, :new, :create, :edit, :update, :destroy] do
      post :assign_item_category,  on: :member
      post :unlink_item_category,  on: :member
    end
    get 'other_stores', to: 'other_stores#index'
    resources :store_actions, only: [] do
      get  'buy',      on: :collection
      post 'buy',      on: :collection
      post 'sell',     on: :collection
    end
  end

end
