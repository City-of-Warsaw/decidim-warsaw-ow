# frozen_string_literal: true

require "decidim/faker/localized"
require "decidim/dev"

FactoryBot.define do
  factory :offer, class: "Decidim::Volunteering::Offer" do
    organization { create(:organization) }
    title { generate_localized_title(:offer_title) }
    description { generate_localized_description(:offer_description) }
    registration_method { Decidim::Volunteering::Offer.registration_methods.keys.first }
    registration_extra_data { "Some registration extra data" }
    recipients { Decidim::Volunteering::Offer::RECIPIENTS.keys }
    offer_types { Decidim::Volunteering::Offer::OFFER_TYPES.keys }
    visibility_start_date { Time.zone.today }
    visibility_end_date { Time.zone.today.end_of_year }
    engagement_time { Decidim::Volunteering::Offer.engagement_times.keys.first }
    location_type { Decidim::Volunteering::Offer.location_types.keys.first }
    address_street { Faker::Address.street_name }
    address_number { Faker::Number.digit }
    address_premises {}
    address_postal_code { Faker::Address.zip_code }
    address_city { "Warsaw" }
    location {}
    volunteer_age { Decidim::Volunteering::Offer.volunteer_ages.keys.first }
    volunteer_benefits {}
    contact_email { Faker::Internet.email }
    contact_phone_number { Faker::PhoneNumber.phone_number }
  end
end
