# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferEventUpdateMailer < ApplicationMailer
          include Decidim::LocalisedMailer

          def notify_event_update(user, offer, offer_event, changes)
            @user = user
            @offer = offer
            @offer_event = offer_event
            @changes = changes
            @organization = offer.organization

            subject = I18n.t(
              "decidim.volunteering.offers.admin.mailer.offer_event_update_mailer.event_update.subject",
              event_title: translated_attribute(offer_event.title),
              offer_title: translated_attribute(offer.title)
            )

            mail(to: user.email, subject: subject)
          end

          def notify_block_update(user, offer, offer_event, changes)
            @user = user
            @offer = offer
            @offer_event = offer_event
            @changes = changes
            @organization = offer.organization

            subject = I18n.t(
              "decidim.volunteering.offers.admin.mailer.offer_event_update_mailer.block_update.subject",
              event_title: translated_attribute(offer_event.title),
              offer_title: translated_attribute(offer.title)
            )

            mail(to: user.email, subject: subject)
          end
        end
      end
    end
  end
end
