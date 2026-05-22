# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferSchemaOrgService
        include SanitizeHelper
        include TranslatableAttributes

        def initialize(offer)
          @offer = offer
        end

        def build
          schema = {
            "@context": "https://schema.org/",
            "@type": "JobPosting",
            "title": strip_tags(translated_attribute(@offer.title)),
            "description": strip_tags(translated_attribute(@offer.description)).squish,
            "hiringOrganization": hiring_organization,
            "datePosted": @offer.visibility_start_date.to_date.iso8601,
            "validThrough": @offer.visibility_end_date.to_date.iso8601,
            "employmentType": "volunteer",
            "responsibilities": @offer.tasks.pluck(:title).map { |title| translated_attribute(title) },
            "incentiveCompensation": I18n.t("decidim.volunteering.offers.schema_org.incentive_compensation")
          }

          add_qualifications(schema)
          add_job_benefits(schema)
          add_job_location(schema)
          add_job_remote_location(schema)
          add_work_hours(schema)

          schema.to_json
        end

        private

        def add_qualifications(schema)
          qualifications_content = []
          minimum_age_content = I18n.t("decidim.volunteering.offers.volunteer_age.#{Decidim::Volunteering::Offer::VOLUNTEER_AGE.key(@offer.volunteer_age)}")
          qualifications_content << I18n.t("decidim.volunteering.offers.schema_org.minimum_volunteer_age", age: minimum_age_content)
          qualifications_content.concat(@offer.additional_requirements.pluck(:title).map { |title| translated_attribute(title) })
          schema.merge!({ "qualifications": qualifications_content.join(", ") })
        end

        def add_job_benefits(schema)
          return if @offer.volunteer_benefits.blank? && @offer.extra_benefits.blank?

          benefits = @offer.volunteer_benefits
                           .map { |benefit| I18n.t(benefit, scope: "decidim.volunteering.offers.type_of_benefits") }
          extra_benefits = @offer.extra_benefits.map { |benefit| translated_attribute(benefit.title) }
          schema.merge!({ "jobBenefits": benefits.concat(extra_benefits).join(", ") })
        end

        def add_job_location(schema)
          return unless @offer.location_type_exact_address? || @offer.location_type_away?

          schema.merge!({ "jobLocation": job_location })
        end

        def add_job_remote_location(schema)
          return unless @offer.location_type_online?

          schema.merge!(remote_job_location)
        end

        def add_work_hours(schema)
          work_hours_content = if @offer.engagement_time_provide_guidelines?
                                 translated_attribute(@offer.engagement_time_guidelines)
                               else
                                 I18n.t("determined_individually", scope: "decidim.volunteering.offers.engagement_times")
                               end
          schema.merge!({ "workHours": work_hours_content })
        end

        def hiring_organization
          organization = {
            "@type": "Organization",
            "name": @offer.institution.name
          }
          organization.merge!({ "sameAs": @offer.institution.website }) if @offer.institution.website.present?
          organization.merge!({ "logo": @offer.institution.attached_uploader(:logo).variant_url(:profile).presence || "" }) if @offer.institution.attached_uploader(:logo).present?

          organization
        end

        def job_location
          {
            "@type": "Place",
            "name": @offer.place_name,
            "address": {
              "@type": "PostalAddress",
              "streetAddress": @offer.full_street_name,
              "addressLocality": @offer.address_city,
              "postalCode": @offer.address_postal_code,
              "addressCountry": "PL"
            }
          }
        end

        def remote_job_location
          {
            "applicantLocationRequirements": {
              "@type": "Country",
              "name": "PL"
            },
            "jobLocationType": "TELECOMMUTE"
          }
        end

        def qualifications
          qualifications_content = []
          qualifications_content << "#{I18n.t("decidim.volunteering.offers.volunteer_age_title")}: #{@offer.volunteer_age}" if @offer.volunteer_age&.positive?
          qualifications_content.concat(@offer.additional_requirements.pluck(:title).map { |title| translated_attribute(title) })
          { "qualifications": qualifications_content.join(", ") }
        end
      end
    end
  end
end
