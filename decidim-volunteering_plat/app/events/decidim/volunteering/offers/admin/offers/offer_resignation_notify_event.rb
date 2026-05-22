# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          # Event triggered when a volunteer resigns from an offer
          # Notifies the organizer about the resignation
          #
          # IMPORTANT: Uses offer as resource (not application) to avoid cascade deletion
          # when the application is deleted
          class OfferResignationNotifyEvent < Decidim::Events::SimpleEvent
            def notification_title
              I18n.t(
                "decidim.admin.volunteering.offers.notifications.offer_resignation_notify.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            # Override resource_path to link to offer instead of deleted application
            def resource_path
              return nil unless resource

              Decidim::ResourceLocatorPresenter.new(resource).path
            end

            # Override resource_url to link to offer instead of deleted application
            def resource_url
              return nil unless resource

              Decidim::ResourceLocatorPresenter.new(resource).url
            end

            private

            def title_text
              I18n.t("decidim.admin.volunteering.offers.notifications.offer_resignation_notify.title")
            end

            def body_text
              I18n.t("decidim.admin.volunteering.offers.notifications.offer_resignation_notify.body")
            end

            def prepared_offer_title
              # Use snapshot from extra hash (application data before deletion)
              title = extra[:offer_title] || resource.title
              content_tag(:q, translated_attribute(title), class: "font-bold")
            end
          end
        end
      end
    end
  end
end
