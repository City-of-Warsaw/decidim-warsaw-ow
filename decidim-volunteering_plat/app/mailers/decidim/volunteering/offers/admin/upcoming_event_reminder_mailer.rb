# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpcomingEventReminderMailer < Decidim::ApplicationMailer
          include Decidim::TranslationsHelper
          include ActionView::Helpers::SanitizeHelper
          include Decidim::ApplicationHelper

          helper Decidim::ResourceHelper
          helper Decidim::TranslationsHelper
          helper Decidim::ApplicationHelper

          # Sends upcoming event/block reminder to a volunteer 48h before event starts
          # This email can be disabled by user in notification preferences
          #
          # @param user [Decidim::User] The volunteer to notify
          # @param offer_event_block [Decidim::Volunteering::Offers::OfferEventBlock] The block/event starting soon
          # @param offer [Decidim::Volunteering::Offer] The offer containing the event
          # EMAIL_OFERTA_WYDARZENIE_NADCHODZĄCE_W
          def send_upcoming_event_reminder(user, offer_event_block, offer)
            return unless user
            return unless offer_event_block
            return unless offer

            @user = user
            @offer_event_block = offer_event_block
            @offer_event = offer_event_block.offer_event
            @offer = offer
            @organization = offer.organization
            @is_virtual_block = offer_event_block.virtual_block?

            with_user(@user) do
              # Determine subject based on whether it's a single event or a block
              subject_key = @is_virtual_block ? "subject_event" : "subject_block"

              subject = I18n.t(
                subject_key,
                scope: "decidim.volunteering.offers.mailer.upcoming_event_reminder",
                event_title: translated_attribute(@offer_event.title)
              )

              mail(to: @user.email, subject: subject)
            end
          end
        end
      end
    end
  end
end
