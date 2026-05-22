# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic that creates a new offer.
        class CreateOfferVersion < Decidim::Command
          include ::Decidim::MultipleAttachmentsMethods
          include ::Decidim::GalleryMethods
          include ActsAsOfferCrud

          include Decidim::Volunteering::Forms::RegistrationFormCreator

          delegate :current_organization, to: :form
          delegate :current_user, to: :form

          # Public: Initializes the command.
          #
          # form - A form object with the params.
          def initialize(form, questionnaire_form, parent_offer)
            @form = form
            @questionnaire_form = questionnaire_form
            @parent_offer = parent_offer
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid.
          # - :invalid if the form was not valid and we could not proceed.
          #
          # Returns nothing.
          def call
            set_questionnaire_base_fields
            @form.parent_offer = @parent_offer
            return broadcast(:invalid) if form.invalid? || @questionnaire_form.invalid?
            return broadcast(:invalid, :institution_not_verified) unless institution_can_create_offers?

            if process_attachments?
              build_attachments
              return broadcast(:invalid) if attachments_invalid?
            end

            if process_gallery?
              build_gallery
              return broadcast(:invalid) if gallery_invalid?
            end

            offer = create_offer

            if offer.persisted?
              broadcast(:ok, offer)
            else
              broadcast(:invalid, offer)
            end
          end

          def questionnaire_for = offer

          private

          attr_reader :form, :attachment, :offer

          def create_offer
            @offer = build_offer
            return @offer unless @offer.valid?

            @offer.transaction do
              @offer.save!

              @attached_to = @offer
              create_attachments if process_attachments?
              create_gallery if process_gallery?

              assign_categories(@offer)
              create_tasks(@offer)
              create_additional_requirements(@offer)
              create_positions(@offer) if @offer.positions_enabled? && !@parent_offer.status_active?
              create_extra_benefits(@offer)
              process_registration_questionnaire
            end

            @offer
          end

          def build_offer
            Decidim::Volunteering::Offer.new(offer_attributes_from_form)
          end

          def assign_categories(offer)
            offer.categories = Decidim::Volunteering::Offers::Category.where(id: form.categories)
          end

          def create_tasks(offer)
            form.tasks_to_persist.each do |task|
              Decidim::Volunteering::Task.create!(
                offer:,
                title: task.title
              )
            end
          end

          def create_additional_requirements(offer)
            form.additional_requirements_to_persist.each do |additional_requirement|
              Decidim::Volunteering::AdditionalRequirement.create!(
                offer:,
                title: additional_requirement.title
              )
            end
          end

          def create_positions(offer)
            form.positions_to_persist.each do |position|
              Decidim::Volunteering::Position.create!(
                offer:,
                title: position.title,
                description: position.description
              )
            end
          end

          def create_extra_benefits(offer)
            form.extra_benefits_to_persist.each do |extra_benefit|
              Decidim::Volunteering::Benefit.create!(
                offer:,
                title: extra_benefit.title
              )
            end
          end

          def institution_can_create_offers?
            institution = @parent_offer&.institution

            return false unless institution

            # Block only NEW status - organizer must wait for admin action
            institution.status != Institutions::Enums::InstitutionStatus::NEW
          end
        end
      end
    end
  end
end
