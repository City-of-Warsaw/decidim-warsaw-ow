# frozen_string_literal: true

require "decidim/core/test/factories"

FactoryBot.define do
  factory :bulletin_list, class: "Decidim::Bulletin::List" do
    name { Faker::Company.name }
    description { Faker::Lorem.paragraph }
    is_system { false }
    visible_to_roles { [] }
    email_server { create(:bulletin_email_server) }
  end

  factory :bulletin_email_server, class: "Decidim::Bulletin::EmailServer" do
    name { Faker::Company.name }
    provider { "smtp" }
    smtp_settings do
      {
        address: Faker::Internet.domain_name,
        port: 587,
        user_name: Faker::Internet.user_name,
        password: Faker::Internet.password,
        from_email: Faker::Internet.email
      }
    end
  end

  factory :bulletin_list_subscription, class: "Decidim::Bulletin::ListSubscription" do
    bulletin_list { create(:bulletin_list) }
    user { create(:user) }
    email { user.email }
    gdpr_accepted { true }
    unsubscribed_at { nil }
  end
end
