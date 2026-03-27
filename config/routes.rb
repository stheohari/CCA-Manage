# frozen_string_literal: true

Rails.application.routes.draw do
  mount EpiCas::Engine, at: '/'
  devise_for :users

  # Suppliers list, CSV uploading links
  get 'suppliers/upload', to: 'suppliers#upload'
  post 'suppliers/upload', to: 'suppliers#upload_csv'
  resources :suppliers

  resources :items, only: %i[index]
  resources :cca, only: %i[show]
  resources :purchases, only: %i[index show new] do
    collection do
      get :pending
    end
  end

  resources :items
  resource :api do
    get 'suppliers(/:search_string)', to: 'suppliers#complete'
  end

  # Training type management (REQ-34)
  resources :training_modules, except: [:show]

  # Training assignment and completion (REQ-32, REQ-33)
  resources :users, only: [] do
    resources :assigned_trainings, only: [:index, :new, :create, :destroy] do
      member do
        patch :mark_complete
      end
    end
  end

  root 'pages#home'
end
