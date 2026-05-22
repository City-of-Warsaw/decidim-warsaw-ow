# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        # Event triggered when an organizer's account is detached from an institution
        # This notifies the organizer about the detachment
        #
        # IMPORTANT: Uses organization as stable resource to avoid cascade deletion
        class OrganizerDetachedEvent < Decidim::Events::SimpleEvent
          def notification_title
            title_text = I18n.t("decidim.volunteering.institutions.events.organizer_detached.title")
            body_text = I18n.t(
              "decidim.volunteering.institutions.events.organizer_detached.body",
              institution_name: prepared_institution_name_plain
            )

            ("<p><strong>#{title_text}</strong></p><p>#{body_text}</p>").html_safe
          end

          # Disable automatic email sending - only system notifications
          def email_enabled?
            false
          end

          # Override resource_path since organizer might not have institution anymore
          def resource_path
            nil
          end

          def resource_url
            nil
          end

          private

          def prepared_institution_name_plain
            extra[:institution_name] || ""
          end
        end
      end
    end
  end
end
