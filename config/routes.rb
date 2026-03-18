Rails.application.routes.draw do
  mount EpiCas::Engine, at: '/'
  devise_for :users
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  resources :purchases
  # Suppliers list, CSV uploading links
  resources :suppliers
  get 'suppliers/upload', to: 'suppliers#upload'
  post 'suppliers/upload', to: 'suppliers#upload_csv'

  # Defines the root path route ("/")
  root 'pages#home'
end
