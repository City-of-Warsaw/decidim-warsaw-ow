# frozen_string_literal: true

require "decidim/faker/localized"
require "decidim/dev"

FactoryBot.define do
  factory :news, class: "Decidim::Volunteering::News::News" do
    organization { create(:organization) }
    title { generate_localized_title(:title) }
    body { generate_localized_description(:body) }
    published_at { nil }
    visibility_start_date { 1.day.ago }
    visibility_end_date { 1.year.from_now }
    author { create(:user, :admin, organization:) }
  end

  trait :unpublished do
    published_at { nil }
  end

  trait :published do
    published_at { Time.current }
  end
end
