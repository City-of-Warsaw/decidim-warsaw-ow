# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class UpdateInstitution < Decidim::Command
          include Decidim::VolunteeringPlat::DataFormattingHelper
          include ::Decidim::AttachmentAttributesMethods

          def initialize(form, institution)
            @form = form
            @institution = institution
          end

          def call
            return broadcast(:invalid) if form.invalid?

            transaction do
              update_institution!
            end

            broadcast(:ok)
          end

          private

          attr_reader :form, :institution

          def update_institution!
            Decidim.traceability.update!(
              institution,
              form.current_user,
              institution_attributes
            )
          end

          def institution_attributes
            {
              name: form.name,
              short_name: form.short_name,
              description: form.description,
              email: form.email,
              phone_number: normalize_phone_number(form.phone_number),
              website: form.website,
              street_name: form.street_name,
              building_no: form.building_no,
              apartment_no: form.apartment_no,
              postal_code: normalize_zip_code(form.postal_code),
              city: form.city,
              nip: form.nip,
              krs: form.krs,
              regon: form.regon,
              is_branch: form.is_branch,
              legal_form: form.legal_form,
              video: form.video,
              contact_email: form.contact_email,
              contact_phone: normalize_phone_number(form.contact_phone),
              contact_additional_info: form.contact_additional_info,
              faq_about_us: form.faq_about_us,
              faq_mission_values: form.faq_mission_values,
              faq_volunteers_role: form.faq_volunteers_role,
              faq_what_makes_us_unique: form.faq_what_makes_us_unique,
              faq_volunteers_support: form.faq_volunteers_support,
              social_media: form.social_media || {}
            }.merge(attachment_attributes(:logo))
          end
        end
      end
    end
  end
end
