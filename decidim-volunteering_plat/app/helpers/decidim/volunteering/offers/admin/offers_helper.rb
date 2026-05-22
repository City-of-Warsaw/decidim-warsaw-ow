# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Helper methods for displaying offers in admin interface
        module OffersHelper

          include Decidim::VolunteeringPlat::IconWithTooltipHelper

          def last_offer_update(offer)
            return l(offer.drafts.first.submission_date) if offer.drafts.present?

            return l(offer.submission_date) if offer.verified_at.blank?

            offer.submission_date > offer.verified_at ? l(offer.submission_date) : l(offer.verified_at)
          end

          # Checks if the offer is a draft.
          #
          # @param offer [Decidim::Volunteering::Offer] The offer to check
          # @return [Boolean] true if the offer is a draft
          def offer_is_draft?(offer)
            offer.status_draft?
          end

          # Returns the display value for a field, showing "brak" (none) for draft offers with empty fields.
          #
          # @param offer [Decidim::Volunteering::Offer] The offer
          # @param value [Object] The field value to display
          # @return [String] The display value or "brak" for empty draft fields
          def offer_display_value(offer, value)
            return value if value.present?
            return I18n.t("decidim.volunteering.offers.admin.draft.missing_value") if offer.status_draft?
            
            value
          end

          # Returns the display title for the offer in admin lists.
          # If the offer has a revision version with a changed title, returns the revision title.
          # Otherwise, returns the main offer title.
          #
          # @param offer [Decidim::Volunteering::Offer] The offer to get the title for
          # @return [Hash] The title hash (translatable attribute)
          def offer_display_title(offer)
            # Find revision offer if it exists
            revision_offer = offer.drafts.find_by(status: "revision")

            # If there's no revision, return the main offer title
            return offer.title unless revision_offer

            # Check if the title has changed in the revision
            main_title = translated_attribute(offer.title)
            revision_title = translated_attribute(revision_offer.title)

            # If titles are different, use the revision title
            if main_title != revision_title
              revision_offer.title
            else
              offer.title
            end
          end

          # Checks if currently edited offer was published before.
          def offer_was_published?
            return false if @offer.blank?

            published_offer_statuses = %w(active published_changes_required published_verifying expired)

            offer = @offer.parent_offer.presence || @offer

            published_offer_statuses.member?(offer.status)
          end

          def disabled_field_tooltip
            ow_icon_with_tooltip "question-mark", t("decidim.volunteering.offers.disabled_field_explanation") if offer_was_published?
          end

          # Returns the display visibility end date for the offer in admin lists.
          # If the offer has a revision version with a changed end date, returns the revision date.
          # Otherwise, returns the main offer end date.
          #
          # @param offer [Decidim::Volunteering::Offer] The offer to get the end date for
          # @return [Date, Time] The visibility end date
          def offer_display_visibility_end_date(offer)
            # Find revision offer if it exists
            revision_offer = offer.drafts.find_by(status: "revision")

            # If there's no revision, return the main offer end date
            return offer.visibility_end_date unless revision_offer

            # Check if the end date has changed in the revision
            if offer.visibility_end_date != revision_offer.visibility_end_date
              revision_offer.visibility_end_date
            else
              offer.visibility_end_date
            end
          end

          # Returns the display recipients (offer type) for the offer in admin lists.
          # If the offer has a revision version with changed recipients, returns the revision recipients.
          # Otherwise, returns the main offer recipients.
          #
          # @param offer [Decidim::Volunteering::Offer] The offer to get the recipients for
          # @return [Array] The recipients array
          def offer_display_recipients(offer)
            # Find revision offer if it exists
            revision_offer = offer.drafts.find_by(status: "revision")

            # If there's no revision, return the main offer recipients
            return offer.recipients unless revision_offer

            # Check if the recipients have changed in the revision
            if offer.recipients != revision_offer.recipients
              revision_offer.recipients
            else
              offer.recipients
            end
          end

          # Returns the display registration method for the offer in admin lists.
          # If the offer has a revision version with changed registration method, returns the revision method.
          # Otherwise, returns the main offer registration method.
          #
          # @param offer [Decidim::Volunteering::Offer] The offer to get the registration method for
          # @return [String] The registration method
          def offer_display_registration_method(offer)
            # Find revision offer if it exists
            revision_offer = offer.drafts.find_by(status: "revision")

            # If there's no revision, return the main offer registration method
            return offer.registration_method unless revision_offer

            # Check if the registration method has changed in the revision
            if offer.registration_method != revision_offer.registration_method
              revision_offer.registration_method
            else
              offer.registration_method
            end
          end
        end
      end
    end
  end
end
