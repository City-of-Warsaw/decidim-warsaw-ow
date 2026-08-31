# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module OfferApplicationsFilteringHelper

          include Volunteering::Admin::FilterableHelper

          def position_dropdown_options
            @positions.map { |position| [translated_attribute(position.title), position.id] }
          end

          def status_dropdown_options
            [
              [t("awaiting", scope: "decidim.volunteering.offers.user_applications.statuses"), "awaiting"],
              [t("in_recruitment", scope: "decidim.volunteering.offers.user_applications.statuses"), "in_recruitment"],
              [t("accepted", scope: "decidim.volunteering.offers.user_applications.statuses"), "accepted"],
              [t("rejected", scope: "decidim.volunteering.offers.user_applications.statuses"), "rejected"],
              [t("resignation", scope: "decidim.volunteering.offers.user_applications.statuses"), "resignation"],
            ].sort_by { |row| ActiveSupport::Inflector.transliterate(row.first) }
          end

          def tags_dropdown_options
            @tags.map { |tag| [translated_attribute(tag.name), tag.id] }
          end

          def applied_filter?
            params.dig(:q, :application_status).present? || params.dig(:q, :offer_position).present? || params.dig(:q, :offer_tags)&.compact_blank.present?
          end
        end
      end
    end
  end
end