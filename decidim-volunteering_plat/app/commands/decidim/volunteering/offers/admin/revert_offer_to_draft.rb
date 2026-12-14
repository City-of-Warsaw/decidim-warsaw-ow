# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command to revert an offer from verifying or revision status back to draft.
        # This allows organizers to pull back their offer from verification or revision,
        # update it with form data, and save it as draft without creating a revision version.
        class RevertOfferToDraft < Decidim::Command
          include ::Decidim::MultipleAttachmentsMethods
          include Decidim::Volunteering::DocumentCleanup
          include ::Decidim::GalleryMethods
          include ActsAsOfferCrud
          include Decidim::Volunteering::Forms::RegistrationFormCreator

          # Public: Initializes the command.
          #
          # form             - A form object with the params.
          # offer            - The offer to revert to draft.
          # questionnaire_form - A form object for the questionnaire.
          # current_user     - The current user.
          def initialize(form, offer, questionnaire_form, current_user)
            @form = form
            @offer = offer
            @questionnaire_form = questionnaire_form
            @current_user = current_user
            @questionnaire = @offer.questionnaire
            @attached_to = @offer
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when offer is successfully reverted to draft.
          # - :invalid if the offer cannot be reverted.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid, :not_verifying) unless @offer.status_verifying? || @offer.status_revision?
            return broadcast(:invalid, :not_authorized) unless can_revert?
            return broadcast(:invalid, :no_fields_filled) unless any_field_filled?

            set_questionnaire_base_fields

            @offer.transaction do
              if process_attachments?
                build_attachments
                # Skip strict validation for drafts
              end

              if process_gallery?
                build_gallery
                # Skip strict validation for drafts
              end

              # Update offer with form data
              update_offer_as_draft
              update_tasks(@offer)
              update_additional_requirements(@offer)
              update_positions(@offer) if @offer.positions_enabled
              update_extra_benefits(@offer)
              update_categories

              photo_cleanup!
              document_cleanup!
              create_attachments if process_attachments?
              create_gallery if process_gallery?

              process_registration_questionnaire
            end

            broadcast(:ok, @offer)
          end

          def questionnaire_for = @offer

          private

          attr_reader :form, :offer, :current_user

          def can_revert?
            # Only organizers from the same institution can revert to draft
            # Admins cannot revert - they should approve or reject
            return false if @current_user.admin?
            return true if @current_user.organizer? && @current_user.institution == @offer.institution

            false
          end

          def update_offer_as_draft
            # Update offer with form data and set status to draft
            attributes_to_update = offer_attributes_from_form.merge(
              institution: @offer.institution,
              status: 'draft'
            )

            Decidim.traceability.update!(
              @offer,
              @current_user,
              attributes_to_update,
              visibility: 'admin-only'
            )
          end

          def update_categories
            @offer.categories = Decidim::Volunteering::Offers::Category.where(id: form.categories)
          end

          def any_field_filled?
            # Check if at least one field is filled in the form
            form.title.present? ||
              form.description.present? ||
              form.categories.present? ||
              form.tasks.any? { |task| task[:name].present? || task[:description].present? }
          end
        end
      end
    end
  end
end
