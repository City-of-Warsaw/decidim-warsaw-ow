# frozen_string_literal: true

require "active_support/concern"

module Decidim
  module Volunteering
    module Offers
      module Admin
        module ActsAsOfferCrud
          extend ActiveSupport::Concern

          included do
            def offer_attributes_from_form
              parsed_title = Decidim::ContentProcessor.parse_with_processor(:hashtag, form.title, current_organization: form.current_organization).rewrite
              parsed_description = Decidim::ContentProcessor.parse(form.description, current_organization: form.current_organization).rewrite
              parsed_engagement_time_guidelines = Decidim::ContentProcessor.parse(form.engagement_time_guidelines, current_organization: form.current_organization).rewrite

              {
                organization: form.current_organization,
                title: parsed_title,
                description: parsed_description,
                registration_method: form.registration_method,
                registration_extra_data: registration_extra_data,
                recipients: recipients.compact_blank,
                offer_types: form.offer_types.compact_blank,
                visibility_start_date: form.visibility_start_date,
                visibility_end_date: form.format_visibility_end_date.end_of_day,
                engagement_time: form.engagement_time,
                engagement_time_guidelines: parsed_engagement_time_guidelines,
                location_type: form.location_type,
                volunteer_age: form.volunteer_age,
                contact_email: form.contact_email,
                contact_phone_number: form.contact_phone_number,
                volunteer_benefits: form.volunteer_benefits.compact_blank,
                publication_method: form.publication_method,
                positions_enabled: form.positions_enabled,
                decidim_volunteering_institution_id: offer_institution,
                group_min_size: form.group_min_size,
                group_max_size: form.group_max_size,
                modules: form.modules.compact_blank,
                status: :verifying,
                submission_date: Time.zone.now,
                parent_offer: form.parent_offer
              }.merge(location_params)
            end

            def location_params
              case form.location_type.to_sym
              when :exact_address
                {
                  address_street: form.address_street,
                  address_number: form.address_number,
                  address_premises: form.address_premises,
                  address_postal_code: form.address_postal_code,
                  address_city: "Warszawa",
                  address_district: form.address_district,
                  place_name: form.place_name,
                  districts: []
                }
              when :districts
                {
                  address_street: nil,
                  address_number: nil,
                  address_premises: nil,
                  address_postal_code: nil,
                  address_city: nil,
                  place_name: nil,
                  address_district: nil,
                  districts: form.districts.compact_blank
                }
              when :online
                {
                  address_street: nil,
                  address_number: nil,
                  address_premises: nil,
                  address_postal_code: nil,
                  address_city: nil,
                  place_name: nil,
                  address_district: nil,
                  districts: []
                }
              when :away
                {
                  address_street: form.address_street,
                  address_number: form.address_number,
                  address_premises: form.address_premises,
                  address_postal_code: form.address_postal_code,
                  address_city: form.address_city,
                  address_district: nil,
                  place_name: form.place_name,
                  districts: []
                }
              end
            end

            def offer_institution

              return current_user.institution.id if current_user.organizer?

              form.decidim_volunteering_institution_id
            end

            def recipients
              return [form.recipients_type] if form.recipients_type == "individuals"

              form.recipients
            end

            def registration_extra_data
              return form.registration_email if form.email_registration?
              return form.registration_url if form.url_registration?
            end
          end
        end
      end
    end
  end
end
