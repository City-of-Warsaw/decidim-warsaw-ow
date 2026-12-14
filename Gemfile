# frozen_string_literal: true

source "https://rubygems.org"

ruby RUBY_VERSION

gem "decidim", "0.32.2"
# gem "decidim-conferences", "0.32.2"
# gem "decidim-design", "0.32.2"
# gem "decidim-initiatives", "0.32.2"
# gem "decidim-templates", "0.32.2"

gem "decidim-bulletin", path: "./decidim-module-bulletin"
gem "decidim-forms-extended", path: "./decidim-forms-extended"
gem "decidim-ldapadminauth", path: "./decidim-module-ldapadminauth"
gem "decidim-redirects", path: "./decidim-module-redirects"
gem "decidim-rest_api", path: "./decidim-module-rest_api"
gem "decidim-repository", path: "./decidim-module-repository"
gem "decidim-samladminauth", path: "./decidim-module-samladminauth"
gem "decidim-volunteering_plat", path: "./decidim-volunteering_plat"

gem "bootsnap", "~> 1.3"

gem "puma", ">= 6.3.1"

gem "figjam"
gem "wicked_pdf", "~> 2.1"
gem "rubyzip", "~> 2.3"
gem "deface"
gem "caxlsx"
gem "caxlsx_rails"
gem "nokogiri"
gem 'invisible_captcha'
gem "dry-schema"

gem "sentry-rails"
gem "sentry-ruby"
gem "stackprof"

gem "gus_bir1"
gem "sidekiq", "~> 7.3", ">= 7.3.10"
gem "sidekiq-cron"
gem "sidekiq-status"

gem "redis-session-store"

gem "dotenv-rails"
gem "uri", "~> 1.1"

gem "faker"
gem "net-ldap", "0.19"
gem "rectify"
gem "ruby-saml", "~> 1.18.1"
gem "sitemap_generator"

group :development, :test do
  gem "byebug", "~> 11.0", platform: :mri

  gem "brakeman", "~> 6.1"
  gem "decidim-dev", "0.32.2"
  gem "net-imap", "~> 0.5.0"
  gem "net-pop", "~> 0.1.1"
  gem "net-smtp", "~> 0.5.0"
end

group :development do
  gem "letter_opener_web", "~> 2.0"
  gem "listen", "~> 3.1"
  gem "web-console", "~> 4.2"
end

# group :production do
# end
