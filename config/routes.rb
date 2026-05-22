# frozen_string_literal: true

Rails.application.routes.draw do
  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?
  # Override Devise's sessions controller to customize sign-out behavior and sign-in
  devise_scope :user do
    post '/users/sign_in', to: 'sessions#create'
    delete '/users/sign_out', to: 'sessions#destroy'
    # Add alias for registration path to support Decidim core views
    get '/users/sign_up', to: redirect('/rejestracja'), as: :new_user_registration
  end

  # Sitemap routes - must be before Decidim mount to take precedence
  get '/sitemap.xml', to: 'sitemap#xml'
  get '/sitemap.xml.gz', to: 'sitemap#index'
  get "/robots.txt", to: "robots#index", format: "text"
  mount Decidim::Core::Engine => "/"
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Defines the root path route ("/")
  # root "articles#index"
end
