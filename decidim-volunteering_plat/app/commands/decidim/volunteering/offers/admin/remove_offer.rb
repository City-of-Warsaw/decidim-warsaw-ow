# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class RemoveOffer < Decidim::Command

          def initialize(form, offer, user)
            @form = form
            @offer = offer
            @user = user
          end

          def call
            return broadcast(:invalid, :already_deleted) if @offer.status_deleted?

            target_offer = @offer.parent_offer || @offer
            previous_status = target_offer.status
            Decidim.traceability.perform_action!(:delete, target_offer, @user) do
              transaction do
                update_offer_status!
              end
            end

            notify_organizer(previous_status)

            broadcast(:ok, @offer)
          end

          private

          def update_offer_status!
            # Always target the main offer (parent) for deletion
            target_offer = @offer.parent_offer || @offer

            target_offer.status = :deleted
            target_offer.verifier = @user
            if @form.present?
              target_offer.reject_reason = @form.reject_reason
              target_offer.admin_note = @form.admin_note
            end
            target_offer.verified_at = Time.zone.now
            target_offer.save!

            # If we're deleting from a revision, also clean up the revision offer
            if @offer.parent_offer.present?
              # First delete question_extended records to avoid foreign key violations
              if @offer.questionnaire.present?
                @offer.questionnaire.questions.each do |question|
                  Decidim::Forms::Extended::QuestionExtended.where(decidim_forms_question_id: question.id).destroy_all
                end
              end
              @offer.destroy
            end
          end

          def notify_organizer(previous_status)
            main_offer = @offer.parent_offer || @offer
            
            if previous_status == "active" || previous_status == "expired"
              # For active offers use the standard removal email
              Decidim::Volunteering::Offers::Admin::VerificationOfferMailer.send_offer_removal_to_organizer(main_offer).deliver_later
            else
              # For unpublished offers (draft, verifying, changes_required) use different email
              Decidim::Volunteering::Offers::Admin::VerificationOfferMailer.send_unpublished_offer_removal_to_organizer(main_offer).deliver_later
            end
          end
        end
      end
    end
  end
end
