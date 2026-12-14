# frozen_string_literal: true

require "decidim/faker/localized"
require "decidim/dev"

FactoryBot.define do
  factory :news, class: "Decidim::Volunteering::News::News" do
    organization { create(:organization) }
    title { generate_localized_title(:title) }
    body { generate_localized_description(:body) }
    lead { generate_localized_description(:lead) }
    published_at { nil }
    visibility_start_date { nil }
    visibility_end_date { nil }
    slug { generate(:slug) }
    author { create(:user, :admin, organization:) }
    highlight_position { nil }
    status { :active }

    trait :highlighted do
      transient do
        highlight { 1 }
      end

      highlight_position { highlight }
    end
  end

  trait :unpublished do
    published_at { nil }
  end

  trait :published do
    published_at { Time.current }
  end

  trait :with_visibility_start_date do
    visibility_start_date { 1.day.ago }
  end

  trait :with_visibility_end_date do
    visibility_end_date { 1.year.from_now }
  end
end
