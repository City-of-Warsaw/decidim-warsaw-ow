# frozen_string_literal: true

Rails.application.routes.draw do
  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?
  # Override Devise's sessions controller to customize sign-out behavior and sign-in.
  # Decidim 0.32 posts to /:locale/users/sign_in. These routes are declared
  # before the Core mount so MFA and sign-out cleanup still run.
  locale_constraint = { locale: Regexp.union(Decidim::ALLOWED_LOCALES) }
  scope "/:locale", constraints: locale_constraint do
    devise_scope :user do
      post "users/sign_in", to: "sessions#create"
      delete "users/sign_out", to: "sessions#destroy"
    end
  end
  devise_scope :user do
    post "/users/sign_in", to: "sessions#create"
    delete "/users/sign_out", to: "sessions#destroy"
    get "/users/sign_up", to: redirect { |_params, request|
      Decidim::PublicLocaleMount.redirect_path(request, "/rejestracja")
    }, as: :new_user_registration
  end

  # Public volunteering paths moved under /:locale. Old bookmarks keep working.
  match "*path",
        via: :all,
        constraints: Decidim::PublicLocaleMount::UnprefixedConstraint.new,
        to: redirect(Decidim::PublicLocaleMount::Redirector.new)

  # Sitemap routes - must be before Decidim mount to take precedence
  get '/sitemap.xml', to: 'sitemap#xml'
  get '/sitemap.xml.gz', to: 'sitemap#index'
  get "/robots.txt", to: "robots#index", format: "text"
  mount Decidim::Core::Engine => "/"
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Defines the root path route ("/")
  # root "articles#index"
end
