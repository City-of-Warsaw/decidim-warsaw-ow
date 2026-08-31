# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class IndividualApplications < Decidim::Query

          def initialize(offer, filters = {})
            @offer = offer
            @filters = filters || {}
          end

          def query
            query = Decidim::Volunteering::Offers::OfferApplication.where(decidim_volunteering_offer_id: @offer.id).order(:id)
            query = filter_by_application_status(query)
            query = filter_by_offer_position(query)
            filter_by_tags(query)
          end

          def filter_by_application_status(query)
            if @filters[:application_status].present?
              query = query.where(application_status: @filters[:application_status])
            end
            query
          end

          def filter_by_offer_position(query)
            if @filters[:offer_position].present?
              position_id = @filters[:offer_position].to_i
              query = query.joins(:offer_application_positions).where(decidim_volunteering_offer_application_positions: { decidim_volunteering_offer_position_id: position_id })
            end
            query
          end

          def filter_by_tags(query)
            if @filters[:offer_tags]&.compact_blank.present?
              tag_ids = @filters[:offer_tags].map(&:to_i).compact
              if tag_ids.any?
                query = query
                          .joins(:offer_application_tags)
                          .where(offer_application_tags: { decidim_volunteering_offer_tag_id: tag_ids })
                          .distinct
              end
            end
            query
          end

          def default_filter_params
            {
              application_status: nil,
            }
          end
        end
      end
    end
  end
end
