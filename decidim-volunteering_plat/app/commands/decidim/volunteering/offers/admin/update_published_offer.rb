# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic that updates an offer which was previously published.
        class UpdatePublishedOffer < Decidim::Command
          include ::Decidim::MultipleAttachmentsMethods
          include Decidim::Volunteering::DocumentCleanup
          include ::Decidim::GalleryMethods
          include ActsAsOfferCrud
          include Decidim::Volunteering::Forms::RegistrationFormCreator

          delegate :current_user, to: :form

          # Public: Initializes the command.
          #
          # form - A form object with the params.
          # offer - the offer to update.
          def initialize(form, questionnaire_form)
            @form = form
            @questionnaire = offer.questionnaire
            @questionnaire_form = questionnaire_form
            @attached_to = offer
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid.
          # - :invalid if the form was not valid and we could not proceed.
          #
          # Returns nothing.
          def call
            set_questionnaire_base_fields
            return broadcast(:invalid) if form.invalid?
            # For published offers, questionnaire should never be editable
            # Questionnaire can only be edited before the first publication
            should_validate_questionnaire = @questionnaire&.questions_editable? && !offer_was_published?
            return broadcast(:invalid) if should_validate_questionnaire && @questionnaire_form.invalid?

            if process_attachments?
              build_attachments
              return broadcast(:invalid) if attachments_invalid?
            end

            if process_gallery?
              build_gallery
              return broadcast(:invalid) if gallery_invalid?
            end

            transaction do
              PaperTrail.request(enabled: false) do
                update_offer
              end

              update_tasks(offer)
              update_additional_requirements(offer)
              update_positions(offer) if offer.positions_enabled
              update_extra_benefits(offer)

              update_categories

              photo_cleanup!
              document_cleanup!
              create_attachments if process_attachments?
              create_gallery if process_gallery?
              process_registration_questionnaire
            end

            broadcast(:ok, offer)
          end

          def questionnaire_for = offer

          private

          attr_reader :form, :offer, :attachment, :gallery

          def update_offer
            Decidim.traceability.update!(offer, current_user, attributes)
          end

          def update_categories
            offer.categories = Decidim::Volunteering::Offers::Category.where(id: form.categories)
          end

          def attributes
            offer_attributes_from_form.merge({ institution: @offer.institution })
          end

          def update_tasks(offer)
            tasks = []

            form.tasks_to_persist.each do |task|
              task_object = Decidim::Volunteering::Task.new(
                offer:,
                title: task.title
              )
              tasks << task_object
            end

            offer.tasks = tasks
            offer.save!
          end

          def update_additional_requirements(offer)
            additional_requirements = []

            form.additional_requirements_to_persist.each do |additional_requirement|
              add_req_object = Decidim::Volunteering::AdditionalRequirement.new(
                offer:,
                title: additional_requirement.title
              )
              additional_requirements << add_req_object
            end

            offer.additional_requirements = additional_requirements
            offer.save!
          end

          def update_positions(offer)
            positions = []
            form.positions_to_persist.each do |position|
              position_obj = Decidim::Volunteering::Position.new(
                offer:,
                title: position.title,
                description: position.description
              )

              positions << position_obj
            end

            offer.positions = positions
            offer.save!
          end

          def update_extra_benefits(offer)
            extra_benefits = []

            form.extra_benefits_to_persist.each do |extra_benefit|
              extra_benefit_obj = Decidim::Volunteering::Benefit.new(
                offer:,
                title: extra_benefit.title
              )

              extra_benefits << extra_benefit_obj
            end

            offer.extra_benefits = extra_benefits
            offer.save!
          end

          # Check if the offer has been published
          # For UpdatePublishedOffer, this should always return true since we're updating a published offer
          def offer_was_published?
            # Published offers have statuses: active, published_changes_required, published_verifying, expired, or archived
            return true if offer.status_active? || 
                          offer.status_published_changes_required? || 
                          offer.status_published_verifying? ||
                          offer.status_expired? ||
                          offer.status_archived?
            
            # This shouldn't happen in UpdatePublishedOffer context, but handle gracefully
            false
          end
        end
      end
    end
  end
end
