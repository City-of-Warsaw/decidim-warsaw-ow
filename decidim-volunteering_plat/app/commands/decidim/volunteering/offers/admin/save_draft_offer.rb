# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic that saves a draft offer.
        # Draft offers bypass most validations and are only visible to organizers.
        class SaveDraftOffer < Decidim::Command
          include ::Decidim::MultipleAttachmentsMethods
          include ::Decidim::GalleryMethods

          # Public: Initializes the command.
          #
          # form - A form object with the params.
          # questionnaire_form - A form object for the questionnaire (optional).
          def initialize(form, questionnaire_form = nil)
            @form = form
            @questionnaire_form = questionnaire_form
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when at least one field is filled.
          # - :invalid if no fields are filled.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid, :institution_required) if form.decidim_volunteering_institution_id.blank? && form.current_user.admin?
            return broadcast(:invalid, :no_fields_filled) unless any_field_filled?
            return broadcast(:invalid, :institution_not_verified) unless institution_can_create_offers?

            if process_attachments?
              build_attachments
              # Skip attachment validation for drafts - allow saving even with invalid attachments
            end

            if process_gallery?
              build_gallery
              # Skip gallery validation for drafts
            end

            offer = create_draft_offer

            if offer.persisted?
              broadcast(:ok, offer)
            else
              broadcast(:invalid, offer)
            end
          end

          private

          attr_reader :form, :attachment, :offer

          def create_draft_offer
            @offer = build_draft_offer

            return @offer unless @offer.save(validate: false)

            @offer.transaction do
              @attached_to = @offer
              create_attachments if process_attachments? && @attachments.present?
              create_gallery if process_gallery? && @gallery.present?

              assign_categories(@offer) if form.categories.present?
              create_tasks(@offer) if form.tasks_to_persist.any?
              create_additional_requirements(@offer) if form.additional_requirements_to_persist.any?
              create_positions(@offer) if @offer.positions_enabled? && form.positions_to_persist.any?
              create_extra_benefits(@offer) if form.extra_benefits_to_persist.any?
            end

            @offer
          end

          def build_draft_offer
            Decidim::Volunteering::Offer.new(draft_offer_attributes)
          end

          def draft_offer_attributes
            {
              organization: form.current_organization,
              title: generate_title,
              description: form.description.presence || { "pl" => "", "en" => "" },
              registration_method: form.registration_method,
              registration_extra_data: registration_extra_data,
              recipients: recipients.compact_blank,
              offer_types: form.offer_types&.compact_blank || [],
              visibility_start_date: form.visibility_start_date,
              visibility_end_date: form.visibility_end_date.present? ? form.format_visibility_end_date&.end_of_day : nil,
              engagement_time: form.engagement_time,
              engagement_time_guidelines: form.engagement_time_guidelines,
              location_type: form.location_type,
              volunteer_age: form.volunteer_age,
              contact_email: form.contact_email,
              contact_phone_number: form.contact_phone_number,
              volunteer_benefits: form.volunteer_benefits&.compact_blank || [],
              publication_method: form.publication_method,
              positions_enabled: form.positions_enabled,
              decidim_volunteering_institution_id: offer_institution,
              group_min_size: form.group_min_size,
              group_max_size: form.group_max_size,
              modules: form.modules&.compact_blank || [],
              status: :draft,
              parent_offer: form.parent_offer
            }.merge(location_params)
          end

          def generate_title
            return form.title if form.title.present? && form.title.values.any?(&:present?)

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

          def offer_institution
            return form.current_user.institution.id if form.current_user&.organizer?

            form.decidim_volunteering_institution_id
          end

          def recipients
            return [form.recipients_type] if form.recipients_type == "individuals"

            form.recipients || []
          end

          def registration_extra_data
            return form.registration_email if form.email_registration?
            return form.registration_url if form.url_registration?

            nil
          end

          def any_field_filled?
            # Check if at least one meaningful field is filled
            title_filled = form.title.present? && form.title.values.any?(&:present?)
            description_filled = form.description.present? && form.description.values.any?(&:present?)

            title_filled ||
              description_filled ||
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

          def institution_can_create_offers?
            institution = if form.respond_to?(:current_user) && form.current_user&.organizer?
                            form.current_user.institution
                          else
                            Decidim::Volunteering::Institutions::Institution.find_by(id: form.decidim_volunteering_institution_id)
                          end

            return false unless institution

            # Block only NEW status - organizer must wait for admin action
            institution.status != 'new'
          end

          def assign_categories(offer)
            offer.categories = Decidim::Volunteering::Offers::Category.where(id: form.categories)
          end

          def create_tasks(offer)
            form.tasks_to_persist.each do |task|
              Decidim::Volunteering::Task.create!(
                offer: offer,
                title: task.title
              )
            end
          end

          def create_additional_requirements(offer)
            form.additional_requirements_to_persist.each do |additional_requirement|
              Decidim::Volunteering::AdditionalRequirement.create!(
                offer: offer,
                title: additional_requirement.title
              )
            end
          end

          def create_positions(offer)
            form.positions_to_persist.each do |position|
              Decidim::Volunteering::Position.create!(
                offer: offer,
                title: position.title,
                description: position.description
              )
            end
          end

          def create_extra_benefits(offer)
            form.extra_benefits_to_persist.each do |extra_benefit|
              Decidim::Volunteering::Benefit.create!(
                offer: offer,
                title: extra_benefit.title
              )
            end
          end
        end
      end
    end
  end
end
