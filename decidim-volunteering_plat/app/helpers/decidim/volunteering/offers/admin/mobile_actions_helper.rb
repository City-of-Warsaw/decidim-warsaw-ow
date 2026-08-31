# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module MobileActionsHelper
          def individual_applications_mobile_action_items
            app_scope = "decidim.volunteering.offers.user_applications"
            av_scope = "decidim.volunteering.admin.accepted_volunteers"

            [
              { id: "mobile-export-trigger", label: t("export_data", scope: app_scope), icon: "export" },
              { separator: true },
              { label: t("status_change_confirm", scope: app_scope), icon: "clock", dialog: "change-status-modal" },
              { label: t("assign_tag", scope: av_scope), icon: "tag", dialog: "add-tags-modal" },
              { label: t("remove_tag", scope: av_scope), icon: "times", dialog: "delete-tags-modal" },
              { label: t("assign_position", scope: av_scope), icon: "pencil", dialog: "add-positions-modal" },
              { label: t("remove_position", scope: av_scope), icon: "times", dialog: "delete-positions-modal" },
              { label: t("send_message", scope: app_scope), icon: "envelope", form: "bulk-send-message-form" }
            ]
          end

          def accepted_volunteers_mobile_action_items(offer:)
            scope = "decidim.volunteering.admin.accepted_volunteers"

            items = [
              { id: "mobile-export-trigger", label: t("export_data", scope:), icon: "export" },
              { separator: true },
              { label: t("assign_position", scope:), icon: "pencil", dialog: "add-positions-modal" },
              { label: t("remove_position", scope:), icon: "times", dialog: "delete-positions-modal" },
              { separator: true },
              { label: t("assign_tag", scope:), icon: "tag", dialog: "add-tags-modal" },
              { label: t("remove_tag", scope:), icon: "times", dialog: "delete-tags-modal" },
              { separator: true },
              { label: t("send_message", scope:), icon: "envelope", form: "bulk-send-message-form" }
            ]

            if offer.modules.include?("work_card")
              items << { id: "mobile-bulk-select-work-cards-button", label: t("add_work_card", scope:), icon: "plus" }
            end

            items
          end

          def task_team_members_items
            scope = "decidim.admin.volunteering.offers.task_team_members"
            items = [
              { id: "mobile-export-trigger", label: t("export_data", scope:), icon: "export" }
            ]

            if allowed_to_send_messages?
              items << { label: t("send_message", scope:), icon: "envelope", form: "bulk-send-message-form" }
            end

            items
          end

          private

          def allowed_to_send_messages?
            allowed_to?(:manage, :messages, offer:)
          rescue Decidim::PermissionAction::PermissionNotSetError
            false
          end
        end
      end
    end
  end
end
