# frozen_string_literal: true

Rails.application.routes.draw do
  mount EpiCas::Engine, at: '/'
  devise_for :users
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  resources :items, only: %i[index]

  resources :cca, only: %i[show]
  resources :purchases, only: %i[index show new]
  resources :items

  resource :api do
    get 'suppliers(/:search_string)', to: 'suppliers#complete'
  end

  # Defines the root path route ("/")
  root 'pages#home'
end
