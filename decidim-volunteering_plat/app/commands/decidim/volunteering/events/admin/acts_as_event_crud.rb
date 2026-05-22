# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module ActsAsEventCrud
          extend ActiveSupport::Concern

          include ::Decidim::AttachmentAttributesMethods
          include Decidim::VolunteeringPlat::DataFormattingHelper

          included do
            def events_attributes
              {
                title: Decidim::ContentProcessor.parse_with_processor(:hashtag, form.title, current_organization: form.current_organization).rewrite,
                description: Decidim::ContentProcessor.parse(form.description, current_organization: form.current_organization).rewrite,
                organization: form.current_organization,
                event_start_date: form.event_start_date,
                event_end_date: form.event_end_date,
                registration_method: form.registration_method,
                registration_start_date: form.registration_start_date,
                registration_end_date: form.registration_end_date,
                online: form.online?,
                in_person: form.in_person?,
                categories: form.categories.compact_blank,
                main_category: form.main_category,
                recipients: form.recipients.compact_blank,
                location_type: location_type,
                user: form.current_user,
                event_status: form.event_status,
                leading_person: form.leading_person,
                sponsorships: form.sponsorships.compact_blank,
              }.merge(attachment_attributes(:event_image), registration_method_associated_fields, { age: })
            end

            def registration_method_associated_fields
              case form.registration_method
              when "email"
                {
                  registration_extra_data: form.registration_email
                }
              when "external"
                {
                  registration_extra_data: form.registration_url
                }
              else
                {
                  registration_extra_data: nil
                }
              end
            end

            def location_type
              form.location_type if form.in_person?
            end

            def age
              return 0 unless current_user.volunteer? || form.training_category_selected?

              form.age
            end

            def address_fields
              return empty_address unless form.in_person?

              case form.location_type
              when "exact_address"
                {
                  place_name: form.place_name,
                  street_name: form.street_name,
                  building_no: form.building_no,
                  apartment_no: form.apartment_no,
                  postal_code: normalize_zip_code(form.postal_code),
                  city: form.city,
                  district: form.district,
                  districts: [],
                  latitude: form.latitude,
                  longitude: form.longitude
                }
              when "districts"
                empty_address.merge({ districts: form.districts.compact_blank.excluding("all") })
              end
            end

            def empty_address
              {
                place_name: nil,
                street_name: nil,
                building_no: nil,
                apartment_no: nil,
                postal_code: nil,
                city: nil,
                district: nil,
                districts: [],
                latitude: nil,
                longitude: nil
              }
            end
          end
        end
      end
    end
  end
end
