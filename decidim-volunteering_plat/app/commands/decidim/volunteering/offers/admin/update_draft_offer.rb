# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic that updates a draft offer.
        # Draft offers bypass most validations and are only visible to organizers.
        class UpdateDraftOffer < Decidim::Command
          include ::Decidim::MultipleAttachmentsMethods
          include ::Decidim::GalleryMethods

          # Public: Initializes the command.
          #
          # form - A form object with the params.
          # offer - The draft offer to update.
          # questionnaire_form - A form object for the questionnaire (optional).
          def initialize(form, offer, questionnaire_form = nil)
            @form = form
            @offer = offer
            @questionnaire_form = questionnaire_form
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when update is successful.
          # - :invalid if the offer cannot be updated.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid, :not_draft) unless @offer.status_draft?
            return broadcast(:invalid, :no_fields_filled) unless any_field_filled?

            if process_attachments?
              build_attachments
              # Skip attachment validation for drafts
            end

            if process_gallery?
              build_gallery
              # Skip gallery validation for drafts
            end

            update_draft_offer

            broadcast(:ok, @offer)
          rescue ActiveRecord::RecordInvalid => e
            broadcast(:invalid, e.record)
          end

          private

          attr_reader :form, :attachment

          def update_draft_offer
            @offer.transaction do
              update_offer_attributes
              @attached_to = @offer

              # Handle attachments
              cleanup_attachments if @form.context[:remove_documents].present?
              create_attachments if process_attachments? && @attachments.present?

              # Handle gallery
              cleanup_gallery if @form.context[:remove_photos].present?
              create_gallery if process_gallery? && @gallery.present?

              update_categories
              update_tasks
              update_additional_requirements
              update_positions
              update_extra_benefits
            end
          end

          def update_offer_attributes
            @offer.assign_attributes(draft_offer_attributes)
            @offer.save(validate: false)
          end

          def draft_offer_attributes
            {
              title: generate_title,
              description: form.description.presence || @offer.description,
              registration_method: form.registration_method.presence || @offer.registration_method,
              registration_extra_data: registration_extra_data,
              recipients: recipients.compact_blank.presence || @offer.recipients,
              offer_types: form.offer_types&.compact_blank&.presence || @offer.offer_types,
              visibility_start_date: form.visibility_start_date.presence || @offer.visibility_start_date,
              visibility_end_date: form.visibility_end_date.present? ? form.format_visibility_end_date&.end_of_day : @offer.visibility_end_date,
              engagement_time: form.engagement_time.presence || @offer.engagement_time,
              engagement_time_guidelines: form.engagement_time_guidelines.presence || @offer.engagement_time_guidelines,
              location_type: form.location_type.presence || @offer.location_type,
              volunteer_age: form.volunteer_age.presence || @offer.volunteer_age,
              contact_email: form.contact_email.presence || @offer.contact_email,
              contact_phone_number: form.contact_phone_number.presence || @offer.contact_phone_number,
              volunteer_benefits: form.volunteer_benefits&.compact_blank&.presence || @offer.volunteer_benefits,
              publication_method: form.publication_method.presence || @offer.publication_method,
              positions_enabled: form.positions_enabled.nil? ? @offer.positions_enabled : form.positions_enabled,
              group_min_size: form.group_min_size.presence || @offer.group_min_size,
              group_max_size: form.group_max_size.presence || @offer.group_max_size,
              modules: form.modules&.compact_blank&.presence || @offer.modules
            }.merge(location_params)
          end

          def generate_title
            return form.title if form.title.present? && form.title.values.any?(&:present?)

            # Keep existing title if form title is empty
            return @offer.title if @offer.title.present? && @offer.title.values.any?(&:present?)

            timestamp = I18n.l(Time.zone.now, format: "%Y-%m-%d %H:%M")
            default_title = I18n.t("decidim.volunteering.offers.admin.draft.default_title", timestamp: timestamp)
            { "pl" => default_title, "en" => default_title }
          end

          def location_params
            return {} if form.location_type.blank?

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
                districts: form.districts&.compact_blank || []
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
            else
              {}
            end
          end

          def recipients
            return [form.recipients_type] if form.recipients_type == "individuals"

            form.recipients || []
          end

          def registration_extra_data
            return form.registration_email if form.email_registration?
            return form.registration_url if form.url_registration?

            @offer.registration_extra_data
          end

          def any_field_filled?
            # Check if at least one meaningful field is filled
            title_filled = form.title.present? && form.title.values.any?(&:present?)
            description_filled = form.description.present? && form.description.values.any?(&:present?)
            offer_has_data = @offer.title.present? && @offer.title.values.any?(&:present?)

            title_filled ||
              description_filled ||
              offer_has_data ||
              form.registration_method.present? ||
              form.recipients_type.present? ||
              form.offer_types&.compact_blank&.any? ||
              form.visibility_start_date.present? ||
              form.visibility_end_date.present? ||
              form.location_type.present? ||
              form.contact_email.present? ||
              form.contact_phone_number.present? ||
              form.tasks_to_persist.any?
          end

          def update_categories
            @offer.categories = Decidim::Volunteering::Offers::Category.where(id: form.categories) if form.categories.present?
          end

          def update_tasks
            @offer.tasks.destroy_all
            form.tasks_to_persist.each do |task|
              Decidim::Volunteering::Task.create!(
                offer: @offer,
                title: task.title
              )
            end
          end

          def update_additional_requirements
            @offer.additional_requirements.destroy_all
            form.additional_requirements_to_persist.each do |additional_requirement|
              Decidim::Volunteering::AdditionalRequirement.create!(
                offer: @offer,
                title: additional_requirement.title
              )
            end
          end

          def update_positions
            @offer.positions.destroy_all
            return unless @offer.positions_enabled?

            form.positions_to_persist.each do |position|
              Decidim::Volunteering::Position.create!(
                offer: @offer,
                title: position.title,
                description: position.description
              )
            end
          end

          def update_extra_benefits
            @offer.extra_benefits.destroy_all
            form.extra_benefits_to_persist.each do |extra_benefit|
              Decidim::Volunteering::Benefit.create!(
                offer: @offer,
                title: extra_benefit.title
              )
            end
          end

          def cleanup_attachments
            ids_to_remove = @form.context[:remove_documents]
            return unless ids_to_remove.present?

            @offer.documents.where(id: ids_to_remove).destroy_all
          end

          def cleanup_gallery
            ids_to_remove = @form.context[:remove_photos]
            return unless ids_to_remove.present?

            @offer.photos.where(id: ids_to_remove).destroy_all
          end
        end
      end
    end
  end
end
