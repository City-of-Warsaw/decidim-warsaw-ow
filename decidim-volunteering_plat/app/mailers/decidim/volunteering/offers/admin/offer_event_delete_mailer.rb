# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferEventDeleteMailer < Decidim::ApplicationMailer
          include Decidim::TranslationsHelper
          include ActionView::Helpers::SanitizeHelper
          include Decidim::ApplicationHelper

          helper Decidim::ResourceHelper
          helper Decidim::TranslationsHelper
          helper Decidim::ApplicationHelper

          ## EMAIL_OFERTA_WYDARZENIE_USUNIĘTE_W
          def notify_event_deletion(user, offer_event)
            @user = user
            with_user(@user) do
              @organization = user.organization
              @offer_event = offer_event
              @offer = offer_event.offer
              
              subject = I18n.t(
                "event_deletion.subject", 
                scope: "decidim.volunteering.offers.admin.mailer.offer_event_delete_mailer"
              )
              
              mail(to: user.email, subject: subject)
            end
          end

          def notify_block_deletion_with_data(user, offer, offer_event, block_data)
            @user = user
            with_user(@user) do
              @organization = user.organization
              @offer = offer
              @offer_event = offer_event
              @block_data = block_data
              
              subject = I18n.t(
                "block_deletion.subject", 
                scope: "decidim.volunteering.offers.admin.mailer.offer_event_delete_mailer"
              )
              
              mail(to: user.email, subject: subject, template_name: 'notify_block_deletion_with_data')
            end
          end
        end
      end
    end
  end
end
