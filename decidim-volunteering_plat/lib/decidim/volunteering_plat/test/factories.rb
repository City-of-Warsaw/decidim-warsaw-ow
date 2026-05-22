# frozen_string_literal: true

require "decidim/faker/localized"
require "decidim/dev"

FactoryBot.define do
  factory :organizer, parent: :user do
    transient do
      skip_injection { false }
    end

    roles { [Decidim::VolunteeringPlat.role(:organizer)] }
  end

  factory :volunteering, class: "Decidim::VolunteeringPlat::VolunteeringSpace" do
    transient do
      skip_injection { false }
    end
    title { generate_localized_title(:assembly_title, skip_injection:) }
    slug { generate(:assembly_slug) }
    description { generate_localized_description(:assembly_description, skip_injection:) }
    organization
    hero_image { Decidim::Dev.test_file("city.jpeg", "image/jpeg") } # Keep after organization
    banner_image { Decidim::Dev.test_file("city2.jpeg", "image/jpeg") } # Keep after organization
    published_at { Time.current }
    participatory_scope { generate_localized_title(:assembly_participatory_scope, skip_injection:) }
    participatory_structure { generate_localized_title(:assembly_participatory_structure, skip_injection:) }
    announcement { generate_localized_title(:assembly_announcement, skip_injection:) }

    trait :unpublished do
      published_at { nil }
    end

    trait :published do
      published_at { Time.current }
    end

    trait :with_content_blocks do
      transient { blocks_manifests { [:hero] } }

      after(:create) do |volunteering, evaluator|
        evaluator.blocks_manifests.each do |manifest_name|
          create(
            :content_block,
            organization: volunteering.organization,
            scope_name: :volunteering_homepage,
            manifest_name:,
            skip_injection: evaluator.skip_injection,
            scoped_resource_id: volunteering.id
          )
        end
      end
    end
  end
end
