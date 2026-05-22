# frozen_string_literal: true

Rails.application.config.to_prepare do
  # Add devise modules to Decidim::User
  Decidim::User.class_eval do
    devise :lockable unless devise_modules.include?(:lockable)
    devise :confirmable unless devise_modules.include?(:confirmable)
    devise :invitable unless devise_modules.include?(:invitable)
  end
end
