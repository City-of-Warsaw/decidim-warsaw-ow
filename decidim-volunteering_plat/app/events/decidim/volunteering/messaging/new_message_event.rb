# frozen_string_literal: true

module Decidim
  module Volunteering
    module Messaging
      # Event for new message notifications - only system notifications, no emails
      # Email notifications are handled separately by MessageMailer based on message.send_email_notification flag
      class NewMessageEvent < Decidim::Events::SimpleEvent
        def notification_title
          title_text = I18n.t("decidim.volunteering.messaging.events.new_message.title")
          body_text = I18n.t(
            "decidim.volunteering.messaging.events.new_message.body",
            scope_type: scope_type_text,
            scope_name: scope_name_text
          )

          link_html = message_link
          result = "<p><strong>#{title_text}</strong></p><p>#{body_text}</p>#{link_html}"
          result.html_safe
        end

        # Returns HTML for a clickable link to view the message
        def message_link
          return "" unless resource.present? && user.present?

          begin
            url = build_message_redirect_url
            return "" if url.blank?

            link_text = I18n.t("decidim.volunteering.messaging.events.new_message.view_message_link")
            %(<p class="mt-2"><a href="#{url}" class="underline text-primary font-semibold">#{link_text}</a></p>)
          rescue => e
            Rails.logger.error "[NewMessageEvent] Error generating message_link: #{e.message}\n#{e.backtrace.join("\n")}"
            ""
          end
        end

        private

        def scope_type_text
          case extra["scope"]
          when "offer"
            I18n.t("decidim.volunteering.messaging.events.new_message.scope_types.offer")
          when "event", "offer_event"
            I18n.t("decidim.volunteering.messaging.events.new_message.scope_types.event")
          else
            I18n.t("decidim.volunteering.messaging.events.new_message.scope_types.volunteering")
          end
        end

        def scope_name_text
          # Extract name without prefix (e.g. "OFERTA WRZEŚNIOWA1" from "Oferta: OFERTA WRZEŚNIOWA1")
          identifier = extra["scope_identifier"] || ""
          # Remove prefix like "Oferta: ", "Wydarzenie: ", etc.
          identifier.sub(/^[^:]+:\s*/, "")
        end

        # Builds the redirect URL for viewing the message based on user role
        def build_message_redirect_url
          Decidim::Volunteering::Messaging::MessageRedirectUrlBuilder.new(
            message: resource,
            user: user
          ).call
        end
      end
    end
  end
end
