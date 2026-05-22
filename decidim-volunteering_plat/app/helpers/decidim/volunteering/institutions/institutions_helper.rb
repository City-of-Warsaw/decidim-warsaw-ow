# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module InstitutionsHelper

        include Decidim::VolunteeringPlat::UrlHelper

        def faq
          [
            { label: t("about_us", scope: "decidim.volunteering.institutions.faq"), value: institution.faq_about_us },
            { label: t("mission_values", scope: "decidim.volunteering.institutions.faq"), value: institution.faq_mission_values },
            { label: t("volunteers_role", scope: "decidim.volunteering.institutions.faq"), value: institution.faq_volunteers_role },
            { label: t("what_makes_us_unique", scope: "decidim.volunteering.institutions.faq"), value: institution.faq_what_makes_us_unique },
            { label: t("volunteers_support", scope: "decidim.volunteering.institutions.faq"), value: institution.faq_volunteers_support },
          ].filter { |item| translated_attribute(item[:value]).present? }
        end

        def schema_json
          Decidim::Volunteering::Institutions::InstitutionSchemaOrgService.new(@institution).build
        end

        def show_contact_section?
          institution.contact_phone.present? || institution.contact_email.present? || translated_attribute(institution.contact_additional_info).present?
        end

        def video_url
          embed_video_url(institution.video)
        end
      end
    end
  end
end
