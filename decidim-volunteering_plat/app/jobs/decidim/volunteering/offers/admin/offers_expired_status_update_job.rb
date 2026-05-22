# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OffersExpiredStatusUpdateJob < ApplicationJob
          queue_as :default

          def perform(*args)
            offers = Decidim::Volunteering::Offer.status_active.where("visibility_end_date <= :current_time", current_time: Time.zone.now)

            offers.each do |offer|
              offer.update!(status: Offer::statuses[:expired])
            end

            Rails.logger.info "[OffersExpiredStatusUpdateJob] Expired #{offers.size} expired offers." if offers.any?
          end
        end
      end
    end
  end
end