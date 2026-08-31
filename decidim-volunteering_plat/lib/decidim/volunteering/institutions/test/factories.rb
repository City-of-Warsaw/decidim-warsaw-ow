# frozen_string_literal: true

require "decidim/faker/localized"
require "decidim/dev"

FactoryBot.define do
  factory :institution, class: "Decidim::Volunteering::Institutions::Institution" do
    transient do
      skip_injection { false }
    end

    organization
    name { Faker::Company.unique }
    short_name { nil }
    nip { Faker::Company.polish_taxpayer_identification_number }
    regon { Faker::Company.polish_register_of_national_economy }
    description { generate_localized_description(:institution_description) }
    street_name { Faker::Address.street_name }
    building_no { Faker::Address.building_number }
    apartment_no { nil }
    postal_code { "00-000" }
    city { "Warszawa" }
    email { Faker::Internet.email }
    phone_number { "500123456" }
    website { Faker::Internet.url }
    status { :new }
    validation_rejects_count { 0 }
    is_branch { false }
    legal_form { "" }
    video { "" }
    social_media { {} }
    contact_email { Faker::Internet.email }
    contact_phone { "500123456" }
    contact_additional_info { {} }
    faq_about_us { {} }
    faq_mission_values { {} }
    faq_volunteers_role { {} }
    faq_what_makes_us_unique { {} }
    faq_volunteers_support { {} }
    krs { nil }
    logo { Decidim::Dev.test_file("avatar.jpg", "image/jpeg") }
    verification_comment { "" }

    trait :draft do
      status { :draft }
    end

    trait :requires_validation do
      status { :requires_validation }
    end

    trait :requires_cyclic_validation do
      status { :requires_cyclic_validation }
    end

    trait :confirmed do
      status { :confirmed }
    end

    trait :rejected do
      status { :rejected }
    end

    trait :deleted do
      status { :deleted }
      deleted_at { Time.current }
    end

    trait :verified do
      verified_at { Time.current }
      verification_date { Time.current }
      verifier { create(:user) }
    end
  end

  factory :institution_form_attributes, class: "Decidim::Volunteering::Institutions::InstitutionForm" do
    organization { create(:organization) }
    name { Decidim::Faker::Localized.company }
    description { { en: Decidim::Faker::Localized.sentence } }
    short_name { "Skrócona Nazwa instytucji" }
    email { "instytucja@example.org" }
    phone_number { "500123456" }
    website { "https://example.org" }
    street_name { "Testowa" }
    building_no { "1" }
    apartment_no { "" }
    postal_code { "00-000" }
    city { "Warszawa" }
    logo { Rack::Test::UploadedFile.new( Decidim::Dev.test_file("city.jpeg", "image/jpeg"), "image/jpeg" ) }
    nip { ::Faker::Number.number(digits: 11).to_s }
    krs { ::Faker::Number.number(digits: 11).to_s }
    regon { ::Faker::Number.number(digits: 9).to_s }
    is_branch { false }
    legal_form { "" }
    video { "" }
    contact_email { Faker::Internet.unique.email }
    contact_phone { "500123456" }
    faq_about_us { { en: ::Faker::Lorem.paragraph } }
    faq_mission_values { { en: ::Faker::Lorem.paragraph } }
    faq_volunteers_role { { en: ::Faker::Lorem.paragraph } }
    faq_what_makes_us_unique { { en: ::Faker::Lorem.paragraph } }
    faq_volunteers_support { { en: ::Faker::Lorem.paragraph } }
    contact_additional_info { { en: ::Faker::Lorem.paragraph } }
    social_media_labels { [] }
    social_media_urls { [] }

    attributes do
      {
        "name" => name,
        "description" => description,
        "short_name" => short_name,
        "email" => email,
        "phone_number" => phone_number,
        "website" => website,
        "street_name" => street_name,
        "building_no" => building_no,
        "apartment_no" => apartment_no,
        "postal_code" => postal_code,
        "city" => city,
        "logo" => logo,
        "nip" => nip,
        "krs" => krs,
        "regon" => regon,
        "is_branch" => is_branch,
        "legal_form" => legal_form,
        "video" => video,
        "contact_email" => contact_email,
        "contact_phone" => contact_phone,
        "social_media_labels" => social_media_labels,
        "social_media_urls" => social_media_urls
      }
    end

    initialize_with { Decidim::Volunteering::Institutions::InstitutionForm.from_params(attributes).with_context(current_organization: organization) }
  end
end
