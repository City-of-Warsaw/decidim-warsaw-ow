# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # This concern provides methods to handle status-based actions for offers
        module StatusBasedActionsProvider
          extend ActiveSupport::Concern

          included do
            helper_method :available_actions_for

            # Returns available actions for an offer based on its current status and user role
            # Each action is returned as a tuple of [action_id, display_text]
            def available_actions_for(offer)
              if current_user.admin?
                admin_actions_for(offer)
              else
                organizer_actions_for(offer)
              end
            end

            private

            def admin_actions_for(offer)
              actions = case offer.status.to_sym
                when :verifying
                  [
                    [:show_offer_details, "details_and_verification"],
                    [:request_changes, "request_changes"],
                    [:archive_offer, "archive"],
                    [:delete_offer, "delete"],
                  ]
                when :changes_required
                  [
                    [:show_offer_details, "details_and_verification"],
                    [:archive_offer, "archive"],
                    [:edit_offer, "edit"],
                    [:delete_offer, "delete"],
                  ]
                when :active
                  [
                    [:manage_volunteers, "manage_volunteers"],
                    [:go_to_applications, "go_to_applications"],
                    [:show_offer_details, "details_and_verification"],
                    [:edit_published_offer, "edit_published"],
                    [:copy_offer_link, "copy_link"],
                    [:duplicate_offer, "duplicate"],
                    [:expire_offer, "expire"],
                    [:delete_offer, "delete"],
                    [:preview_offer, "preview"],
                  ]
                when :published_verifying
                  [
                    [:manage_volunteers, "manage_volunteers"],
                    [:go_to_applications, "go_to_applications"],
                    [:show_offer_details, "details_and_verification"],
                    [:expire_offer, "expire"],
                    [:delete_offer, "delete"],
                  ]
                when :published_changes_required
                  [
                    [:manage_volunteers, "manage_volunteers"],
                    [:go_to_applications, "go_to_applications"],
                    [:show_offer_details, "details_and_verification"],
                    [:edit_published_offer, "edit_published"],
                    [:expire_offer, "expire"],
                    [:delete_offer, "delete"],
                  ]
                when :expired
                  [
                    [:manage_volunteers, "manage_volunteers"],
                    [:go_to_applications, "go_to_applications"],
                    [:show_offer_details, "details_and_verification"],
                    [:publish_again, "publish_again"],
                    [:duplicate_offer, "duplicate"],
                    [:archive_offer, "archive"],
                    [:delete_offer, "delete"],
                  ]
                when :archived
                  [
                    [:show_offer_details, "details_and_verification"],
                    [:duplicate_offer, "duplicate"],
                    [:delete_offer, "delete"],
                  ]
                when :deleted
                  [
                    [:show_offer_details, "details_and_verification"],
                    [:delete_offer, "delete"],
                  ]
                when :draft
                  [
                    [:edit_offer, "edit"],
                    [:delete_draft_offer, "delete"],
                  ]
                else
                  []
                end

              # Map each action to its translated display text
              actions.map do |action_id, translation_key|
                [
                  action_id.to_s,
                  I18n.t("decidim.volunteering.offers.admin.actions.#{translation_key}")
                ]
              end
            end

            def organizer_actions_for(offer)
              actions = case offer.status.to_sym
                when :draft
                  [
                    [:edit_offer, "edit"],
                    [:delete_draft_offer, "delete"],
                  ]
                when :verifying
                  [
                    [:show_offer_details, "show_details"],
                    [:archive_offer, "archive"],
                    [:withdraw_verification, "withdraw_verification"],
                  ]
                when :changes_required
                  [
                    [:show_offer_details, "show_details"],
                    [:archive_offer, "archive"],
                    [:edit_offer, "edit"],
                  ]
                when :active
                  [
                    [:manage_volunteers, "manage_volunteers"],
                    [:go_to_applications, "go_to_applications"],
                    [:show_offer_details, "show_details"],
                    [:edit_offer, "edit"],
                    [:copy_offer_link, "copy_link"],
                    [:duplicate_offer, "duplicate"],
                    [:expire_offer, "expire"],
                    [:preview_offer, "preview"],
                  ]
                when :published_verifying
                  [
                    [:manage_volunteers, "manage_volunteers"],
                    [:go_to_applications, "go_to_applications"],
                    [:show_offer_details, "show_details"],
                    [:expire_offer, "expire"],
                  ]
                when :published_changes_required
                  [
                    [:manage_volunteers, "manage_volunteers"],
                    [:go_to_applications, "go_to_applications"],
                    [:show_offer_details, "show_details"],
                    [:edit_published_offer, "edit_published"],
                    [:expire_offer, "expire"],
                  ]
                when :expired
                  [
                    [:manage_volunteers, "manage_volunteers"],
                    [:go_to_applications, "go_to_applications"],
                    [:show_offer_details, "show_details"],
                    [:publish_again, "publish_again"],
                    [:duplicate_offer, "duplicate"],
                    [:archive_offer, "archive"],
                  ]
                when :archived
                  [
                    [:show_offer_details, "show_details"],
                    [:duplicate_offer, "duplicate"],
                  ]
                when :deleted
                  []
                else
                  []
                end

              # Map each action to its translated display text
              actions.map do |action_id, translation_key|
                [
                  action_id.to_s,
                  I18n.t("decidim.volunteering.offers.admin.actions.#{translation_key}")
                ]
              end
            end
          end
        end
      end
    end
  end
end
