# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module AdminLog
        class OfferResourceBasePresenter < Decidim::Log::BasePresenter

          private

          def offer_presenter
            offer_id = action_log.extra.dig("offer", "id")
            @offer_presenter ||= Decidim::Log::ResourcePresenter.new(Decidim::Volunteering::Offer.find_by(id: offer_id), h, action_log.extra["offer"] || {})
          end

          def volunteer_presenter
            @volunteer_presenter ||= Decidim::Volunteering::Log::VolunteerUserPresenter.new(nil, h, action_log.extra["volunteer"] || {})
          end

          def i18n_params
            super.merge(
              offer_title: offer_presenter.try(:present),
              volunteer_user: volunteer_presenter.try(:present)
            )
          end
        end
      end
    end
  end
end
