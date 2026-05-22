# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic that completely deletes a draft offer.
        # Unlike regular offers which are soft-deleted, draft offers are permanently removed.
        class DestroyDraftOffer < Decidim::Command
          # Public: Initializes the command.
          #
          # offer        - The draft offer to destroy.
          # current_user - The current user.
          def initialize(offer, current_user)
            @offer = offer
            @current_user = current_user
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and the draft is deleted.
          # - :invalid if the offer is not a draft or cannot be deleted.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid, :not_draft) unless @offer.status_draft?
            return broadcast(:invalid, :not_authorized) unless can_delete?

            @offer.transaction do
              # Delete all associated records
              @offer.tasks.destroy_all
              @offer.positions.destroy_all
              @offer.additional_requirements.destroy_all
              @offer.extra_benefits.destroy_all
              @offer.offer_categories.destroy_all
              
              # Delete attachments if they exist (using try to safely call destroy_all)
              @offer.documents.try(:destroy_all)
              @offer.photos.try(:destroy_all)
              @offer.attachments.try(:destroy_all)
              
              # Delete questionnaire if exists
              @offer.questionnaire&.destroy
              
              # Finally destroy the offer itself
              @offer.destroy!
            end

            broadcast(:ok, @offer)
          rescue ActiveRecord::RecordNotDestroyed => e
            broadcast(:invalid, e.message)
          end

          private

          def can_delete?
            # Only organizers from the same institution can delete draft offers
            return true if @current_user.admin?
            return true if @current_user.organizer? && @current_user.institution == @offer.institution

            false
          end
        end
      end
    end
  end
end
