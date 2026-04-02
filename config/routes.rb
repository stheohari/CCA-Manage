# frozen_string_literal: true

Rails.application.routes.draw do
  mount EpiCas::Engine, at: '/'
  devise_for :users

  # Suppliers list, CSV uploading links
  get 'suppliers/upload', to: 'suppliers#upload'
  post 'suppliers/upload', to: 'suppliers#upload_csv'
  resources :suppliers

  resources :items, only: %i[index]
  resources :ccas, only: %i[index show] do
    collection do
      get :purchases
    end
  end

  resources :purchases, only: %i[index show new create]

  resource :api do
    get 'suppliers(/:search_string)(/:num_rows)', to: 'suppliers#complete'
  end

  # Training type management (REQ-34)
  resources :training_modules, except: [:show]

  # Training assignment and completion (REQ-32, REQ-33)
  resources :users, only: [] do
    resources :assigned_trainings, only: %i[index new create destroy] do
      member do
        patch :mark_complete
      end
    end
  end

  root 'pages#home'
end
