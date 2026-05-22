# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class RejectOffer < Decidim::Command

          def initialize(form, offer, user)
            @form = form
            @offer = offer
            @user = user
          end

          def call
            return broadcast(:invalid) if @form.invalid?

            Decidim.traceability.perform_action!(:suspend, @offer, @user) do
              transaction do
                update_offer_status!
                update_revision_offer_if_exists!
                increment_rejections_count
              end
            end

            notify_organizer

            broadcast(:ok, @offer)
          end

          private

          def update_offer_status!
            # Determine the target offer - if this is a revision offer, use its parent
            target_offer = @offer.parent_offer || @offer

            # Determine new status based on current status
            new_status = case target_offer.status
                         when 'active'
                           :published_changes_required
                         when 'verifying'
                           :changes_required
                         when 'published_verifying'
                           :published_changes_required
                         else
                           # For other statuses, default to changes_required
                           :changes_required
                         end

            target_offer.status = new_status
            target_offer.verifier = @user
            target_offer.reject_reason = @form.reject_reason
            target_offer.admin_note = @form.admin_note
            target_offer.verified_at = Time.zone.now
            target_offer.save!
          end

          def update_revision_offer_if_exists!
            # If we're rejecting a main offer, update its revision offer if it exists
            if @offer.parent_offer.nil?
              revision_offer = @offer.drafts.find_by(status: 'revision')
              return unless revision_offer

              # Update revision offer with reject_reason and admin_note
              revision_offer.reject_reason = @form.reject_reason
              revision_offer.admin_note = @form.admin_note
              revision_offer.verifier = @user
              revision_offer.verified_at = Time.zone.now
              revision_offer.save!
            else
              # If we're rejecting a revision offer, also update the main offer
              @offer.reject_reason = @form.reject_reason
              @offer.admin_note = @form.admin_note
              @offer.verifier = @user
              @offer.verified_at = Time.zone.now
              @offer.save!
            end
          end

          def increment_rejections_count
            target_offer = @offer.parent_offer || @offer
            Decidim::Volunteering::Offer.increment_counter(:rejections_count, target_offer.id)
          end

          def notify_organizer
            main_offer = @offer.parent_offer || @offer
            Decidim::Volunteering::Offers::Admin::VerificationOfferMailer.send_offer_suspended_to_organizer(main_offer).deliver_later
          end
        end
      end
    end
  end
end
