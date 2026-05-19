# frozen_string_literal: true

#
# Route structure:
# /                               - Home/dashboard (PagesController)
# /accessibility                  - Public accessibility statement
# /purchases                      - CRUD + approval workflow actions
# /purchases/pending              - Reviewer/student pending requests
# /suppliers                      - CRUS + CSV upload + autocomplete API
# /items                          - Global CCA purchases (read-only)
# /cca/:id                        - CCA team info page
# /audit_trail                    - Cross-purchase searchable history (staff only)
# /training_modules               - Training type management (admin only)
# /assigned_trainings             - Training assignment and completion

Rails.application.routes.draw do
  mount EpiCas::Engine, at: '/'
  devise_for :users

  # Suppliers list, CSV uploading links
  get 'suppliers/upload', to: 'suppliers#upload'
  post 'suppliers/upload', to: 'suppliers#upload_csv'
  resources :suppliers

  # global purchases page
  resources :items, only: %i[index]

  # show (academic), overview (staff), purchases
  # get 'ccas/import', to: 'ccas#import'
  # post 'ccas/import', to: 'ccas#import_ccas'
  # get 'ccas/import-example', to: 'ccas#import_example'
  # get 'ccas/import-template', to: 'ccas#import_template'
  resources :ccas, only: %i[index show destroy] do
    collection do
      get :purchases
      post :import_ccas
    end
    resources :budgets
  end

  resources :manage_ccas do
    collection do
      post :bulk_update
      get :new_role
      get :import_example
      get :import_template
    end

    member do
      get :edit_role
    end
  end

  resources :team_roles

  # Purchases with approval workflow actions (REQ-14, REQ-17, REQ-21, REQ-24, REQ-25)
  get 'audit_trail', to: 'audit_trail#index'
  resources :purchases, only: %i[show new create edit update] do
    member do
      patch :approve
      patch :decline
      patch :request_more_info
      patch :send_back
      patch :escalate
      patch :withdraw
      patch :mark_ordered
      patch :mark_unable_to_order
      patch :takeover
      patch :prioritise
    end

    collection do
      get :pending
    end
  end

  resource :api do
    get 'suppliers(/:search_string)(/:num_rows)', to: 'suppliers#complete'
  end

  # member management (admins)
  resources :users, path: 'manage_users', except: %i[create] do
    collection do
      post :manual_create
    end

    member do
      patch :reactivate
    end
  end

  resources :staff_accesses, only: [] do
    collection do
      post :bulk_update
    end
  end

  # Training type management (REQ-34)
  resources :training_modules, only: %i[show new create edit update destroy]

  # Training assignment and completion (REQ-32, REQ-33)
  resources :assigned_trainings, path: 'manage_trainings', only: %i[index show new create destroy] do
    member do
      patch :mark_complete
    end
  end

  # Role-based dashboards (routed from pages#home)
  resources :dashboard, only: [] do
    collection do
      get :academic
      get :staff
      get :none
      get :global_manager
    end
  end

  # Marking notifications as read
  resources :user_notifications, only: %i[index update] do
    member do
      get :open
    end
    collection do
      patch :clear_all
    end
  end

  resource :audit_trail, only: [] do
  end

  # Accessibility statement (REQ-43)
  get 'accessibility', to: 'pages#accessibility'

  # switching CCAs
  patch 'current_cca', to: 'current_cca#update'

  root 'pages#home'

  unless Rails.env.development?
    match '/404', to: 'errors#not_found', via: :all
    match '/500', to: 'errors#internal_server_error', via: :all
    match '*path', to: 'errors#not_found', via: :all
  end
end
