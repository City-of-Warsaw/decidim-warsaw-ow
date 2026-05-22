# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      class InstitutionSchemaOrgService
        include SanitizeHelper
        include TranslatableAttributes

        def initialize(institution)
          @institution = institution
        end

        def build
          schema = {
            "@context": "https://schema.org",
            "@type": "Organization",
            "name": @institution.name,
            "description": strip_tags(translated_attribute(@institution.description)).squish
          }
          add_address(schema)
          add_website(schema)
          add_logo(schema)
          add_social_links(schema)
          add_contact_point(schema)

          schema.to_json
        end

        private

        def add_address(schema)
          address = {
            "addressLocality": @institution.city,
            "streetAddress": @institution.full_street,
            "postalCode": @institution.postal_code,
            "addressCountry": "PL"
          }

          schema.merge!({ "address": address })
        end

        def add_contact_point(schema)
          return unless @institution.contact_email.present? || @institution.contact_phone.present?

          contact_schema = {
            "@type": "ContactPoint"
          }
          contact_schema.merge!({ "telephone": @institution.contact_phone }) if @institution.contact_phone.present?
          contact_schema.merge!({ "email": @institution.contact_email }) if @institution.contact_email.present?

          schema.merge!(contact_schema)
        end

        def add_logo(schema)
          return if @institution.attached_uploader(:logo).blank?

          schema.merge!({ "logo": @institution.attached_uploader(:logo).variant_url(:profile).presence || "" })
        end

        def add_social_links(schema)
          return if @institution.social_media.blank?

          schema.merge!({ "sameAs": @institution.social_media.values })
        end

        def add_website(schema)
          return if @institution.website.blank?

          schema.merge!({ "website": @institution.website })
        end
      end
    end
  end
end
