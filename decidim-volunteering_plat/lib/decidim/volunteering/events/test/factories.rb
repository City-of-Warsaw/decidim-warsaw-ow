# frozen_string_literal: true

require "decidim/faker/localized"
require "decidim/dev"

FactoryBot.define do
  factory :event, class: "Decidim::Volunteering::Event" do

    transient do
      skip_injection { false }
    end

    organization { create(:organization) }
    user { create(:user) }
    title { generate_localized_title(:event_title) }
    description { generate_localized_description(:event_description) }
    event_start_date { 1.day.from_now }
    event_end_date { 3.days.from_now }
    registration_start_date { Time.zone.now }
    registration_end_date { event_start_date - 1.minute }
    registration_method { "decidim_form" }
    age { 18 }
    main_category { "training" }
    categories { [] }
    place_name { "Event place" }
    recipients { ["vplat_volunteer"] }
    visits { 0 }
    leading_person { "Leading person" }

    trait :email_registration do
      registration_method { "email" }
      registration_extra_data { ::Faker::Internet.email }
    end

    trait :url_registration do
      registration_method { "url" }
      registration_extra_data { ::Faker::Internet.url }
    end

    trait :exact_address do
      location_type { "exact_address" }
      street_name { "Testowa" }
      building_no { "1" }
      apartment_no { "1" }
      postal_code { "00-000" }
      city { "Warszawa" }
      district { "Bemowo" }
      latitude { "52" }
      longitude { "21" }
    end

    trait :districts do
      districts { ["bemowo"] }
    end

    trait :online_location do
      online { true }
      in_person { false }
    end

    trait :in_person_location do
      online { false }
      in_person { true }
    end

    trait :active do
      event_status { "active" }
    end

    trait :archived do
      event_status { "archived" }
    end

    trait :cancelled do
      event_status { "cancelled" }
    end
  end

  factory :event_application, class: "Decidim::Volunteering::Events::EventApplication" do

    first_name { ::Faker::Name.first_name }
    last_name { ::Faker::Name.last_name }
    email { ::Faker::Internet.email }

    trait :volunteer_under_13 do
      age { 12 }
    end

    trait :volunteer_13 do
      age { 13 }
    end

    trait :volunteer_16 do
      age { 16 }
    end

    trait :adult_volunteer do
      age { 18 }
    end

    trait :as_organizer do
      telephone_number { ::Faker::PhoneNumber.phone_number }
      organization_name { ::Faker::Company.name }
    end
  end
end
