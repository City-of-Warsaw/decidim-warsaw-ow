# frozen_string_literal: true

require "decidim/faker/localized"
require "decidim/dev"

FactoryBot.define do
  factory :offer, class: "Decidim::Volunteering::Offer" do
    organization { create(:organization) }
    institution { create(:institution, organization:) }
    title { generate_localized_title(:offer_title) }
    description { generate_localized_description(:offer_description) }
    registration_method { "decidim_form" }
    registration_extra_data { nil }
    recipients { "individuals" }
    offer_types { "permanent" }
    visibility_start_date { Time.zone.today }
    visibility_end_date { Time.zone.today.end_of_year }
    engagement_time { Decidim::Volunteering::Offer.engagement_times.keys.first }
    engagement_time_guidelines { Decidim::Faker::Localized.localized { "Engagement guidelines" } }
    positions_enabled { false }
    location_type { "exact_address" }
    address_street { "Testowa" }
    address_number { Faker::Number.digit }
    address_premises {}
    address_postal_code { "00-000" }
    address_city { "Warsaw" }
    address_district {}
    districts { [] }
    latitude {}
    longitude {}
    volunteer_age { Decidim::Volunteering::Offer::VOLUNTEER_AGE.keys.first.to_s }
    volunteer_benefits { [] }
    contact_email { Faker::Internet.email }
    contact_phone_number { Faker::PhoneNumber.phone_number }
    publication_method { Decidim::Volunteering::Offer.publication_methods.keys.first }
    modules { [] }
    status { "draft" }
    submission_date { Time.zone.now }
    verified_at { nil }
    verifier { nil }
    reject_reason {}
    rejections_count { 0 }
    admin_note {}
    volunteers_management {}
    group_min_size {}
    group_max_size {}
    last_activated_at {}
    decidim_volunteering_offer_parent_id {}
    legacy_id {}

    trait :address_location do
      location_type { "exact_address" }
      address_street { "Testowa" }
      address_number { "1" }
      address_premises { "1" }
      address_postal_code { "00-000" }
      address_city { "Warsaw" }
      latitude { "52" }
      longitude { "21" }
    end

    trait :away_location do
      location_type { "exact_address" }
      address_street { "Testowa" }
      address_number { "1" }
      address_premises { "1" }
      address_postal_code { "80-222" }
      address_city { "Gdańsk" }
      latitude { "54" }
      longitude { "18" }
    end

    trait :districts_location do
      location_type { "districts" }

      districts { Decidim::VolunteeringPlat::Districts.districts.first.first }
    end

    trait :verified do
      status { "active" }
      verifier { create(:user, organization:) }
      verified_at { Time.zone.now }
    end

    trait :archived do
      status { "archived" }
      verifier { create(:user, organization:) }
    end

    trait :draft do
      status { "draft" }
    end

    trait :verifying do
      status { "verifying" }
    end

    trait :published do
      visibility_start_date { Time.zone.today }
      visibility_end_date { 1.month.from_now }
    end

    trait :pending_publication do
      visibility_start_date { 1.day.from_now }
      visibility_end_date { 1.month.from_now }
    end

    trait :online_location do
      location_type { "online" }
    end

    trait :for_groups do
      group_min_size { 2 }
      group_max_size { 100 }
    end

    trait :for_families do
      recipients { %w(family_groups) }
    end

    trait :for_scholar do
      recipients { %w(scholar_groups) }
    end

    trait :for_employees do
      recipients { %w(employees_groups) }
    end

    trait :with_email_registration do
      registration_method { "email" }
      registration_extra_data { Faker::Internet.email }
    end

    trait :with_url_registration do
      registration_method { "external" }
      registration_extra_data { Faker::Internet.url }
    end
  end
end
