# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      module Offers
        class OffersQuery < Decidim::Query

          include Decidim::SqlSanitizer
          include SortableQuery

          attr_reader :organization

          def initialize(organization, options)
            @organization = organization
            @options = options
          end

          def query
            base_query = Decidim::Volunteering::Offer.where(organization:)
                                                     .includes(:categories, :institution)
                                                     .where("visibility_start_date <= :current_date AND visibility_end_date >= :current_date", current_date: Time.zone.today)
                                                     .status_active
            base_query = filter_by_organizer(base_query) if @options[:organizer_id].present?
            base_query = filter_by_category(base_query) if @options[:category].present?
            base_query = filter_title_by_locale(base_query) if @options[:query].present?
            base_query = filter_by_visibility_start_after(base_query) if @options[:starts_after].present?
            base_query = filter_by_visibility_start_before(base_query) if @options[:starts_before].present?
            sort_query(base_query)
          end

          def self.for(organization, options)
            new(organization, options).query
          end

          private

          def filter_by_category(query)
            # A subquery instead of a join, so the response still lists all categories of the offer
            query.where(id: Decidim::Volunteering::OfferCategory.where(decidim_volunteering_offer_category_id: @options[:category])
                                                                .select(:decidim_volunteering_offer_id))
          end

          def filter_by_organizer(query)
            query.where(decidim_volunteering_institution_id: @options[:organizer_id])
          end

          def filter_by_visibility_start_after(query)
            query.where("decidim_volunteering_offers.visibility_start_date >= ?", @options[:starts_after])
          end

          def filter_by_visibility_start_before(query)
            query.where("decidim_volunteering_offers.visibility_start_date <= ?", @options[:starts_before])
          end

          def allowed_sort_by_options
            %w(created_at visibility_start_date title)
          end

          def filter_title_by_locale(query)
            locale = safe_locale(@options[:locale])
            query.where("decidim_volunteering_offers.title->>? ILIKE ?", locale, "%#{@options[:query]}%")
          end
        end
      end
    end
  end
end
