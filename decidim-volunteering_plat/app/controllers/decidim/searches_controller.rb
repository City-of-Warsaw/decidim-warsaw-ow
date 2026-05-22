# frozen_string_literal: true

module Decidim
  class SearchesController < Decidim::ApplicationController
    include Decidim::ControllerHelpers
    include FormFactory
    include HasSpecificBreadcrumb

    include FilterResource
    include FilterableResource
    include Decidim::VolunteeringPlat::Paginable
    include Decidim::Volunteering::Offers::OffersSortable
    include Decidim::Volunteering::Offers::ApplicationHelper
    include Decidim::Volunteering::Offers::OffersFilteringHelper

    helper Decidim::Volunteering::Offers::ApplicationHelper
    helper Decidim::Volunteering::Offers::OffersPathHelper
    helper Decidim::VolunteeringPlat::DateHelper
    helper Decidim::Volunteering::Offers::OffersFilteringHelper

    helper Decidim::FiltersHelper
    helper_method :term

    SEARCHABLE_TYPES = %w[OffersIndividual OffersGroup EventsVolunteers EventsOrganizers KnowledgeBaseVolunteers KnowledgeBaseOrganizers News Institutions].freeze

    HIGHLIGHTED_RESULTS_COUNT = 3

    def index
      @sections = fetch_data.each_with_object({}) do |result, hash|
        hash[result[:type]] = {
          count: result[:total],
          list: result[:list]
        }
      end
      @results_count = @sections.values.sum { |section| section[:count] }
      @blocks = @sections.map { |type, results| { type => results } } || []

    end

    private

    def default_filter_params
      {
        term: params[:term],
        with_resource_type: nil,
        with_space_state: nil
      }
    end

    def term
      @term ||= filter_params[:term]
    end

    def filters
      filter_params
    end

    def breadcrumb_item
      {
        label: t("decidim.search.name"),
        active: true,
        url: search_path
      }
    end

    def fetch_data
      with_resource_type = filters[:with_resource_type]
      if filters[:with_resource_type].blank?
        params[:per_page] = 3
        params[:page] = 0
      elsif filters[:with_resource_type].present? && params[:per_page].blank?
        params[:per_page] = 25
      end

      SEARCHABLE_TYPES.map do |type|
        method_name = "fetch_#{type.underscore}_data".to_sym
        if with_resource_type.present? && type != with_resource_type
          search_result = send(method_name)
          if search_result.is_a?(Hash) && (search_result.key?(:total) || search_result.key?('total'))
            {
              type: type,
              list: [],
              total: search_result[:total] || search_result['total'] || 0
            }
          else
            {
              type: type,
              list: [],
              total: 0
            }
          end
        else
          search_result = send(method_name)
          if search_result.is_a?(Hash) && (search_result.key?(:total) || search_result.key?('total'))
            {
              type: type,
              list: search_result[:list] || search_result['list'] || [],
              total: search_result[:total] || search_result['total'] || 0
            }
          else
            {
              type: type,
              list: [],
              total: 0
            }
          end
        end
      end
    end

    def fetch_offers_individual_data
      query ||= Decidim::Volunteering::Offers::PublicIndividualsOffers.new(current_organization, filters)
      paginated_results = paginate(order(query.query))

      # Use count instead of size to avoid hash when GROUP BY is present
      total_size = query.query.count

      # Fix for when count returns a hash due to GROUP BY
      if total_size.is_a?(Hash)
        total_size = total_size.values.sum
      end

      {
        list: paginated_results,
        total: total_size
      }
    end

    def fetch_offers_group_data
      query ||= Decidim::Volunteering::Offers::PublicGroupsOffers.new(current_organization, filters)
      paginated_results = paginate(order(query.query))
      total_size = query.query.size.is_a?(Hash) ? query.query.size.values.sum : query.query.size

      {
        list: paginated_results,
        total: total_size
      }
    end

    def fetch_events_volunteers_data
      query = Decidim::Volunteering::Events::VolunteerEvents.new(current_organization, filter_params)
      paginated_results ||= paginate(query.query.sort_by_publish_date(sort_dir || :desc))
      total_size = query.query.size
      {
        list: paginated_results,
        total: total_size
      }
    end

    def fetch_events_organizers_data
      query = Decidim::Volunteering::Events::OrganizerEvents.new(current_organization, filter_params)
      paginated_results ||= paginate(query.query.sort_by_publish_date(sort_dir || :desc))
      total_size = query.query.size
      {
        list: paginated_results,
        total: total_size
      }
    end

    def fetch_knowledge_base_volunteers_data
      query = Decidim::Cms::KnowledgeBase::PublicVolunteersKnowledgeItemSearch.new(current_organization, filter_params)
      paginated_results ||= paginate(query.query.sort_by_publish_date(sort_dir || :desc))
      total_size = query.query.size
      {
        list: paginated_results,
        total: total_size
      }
    end

    def fetch_knowledge_base_organizers_data
      query = Decidim::Cms::KnowledgeBase::PublicOrganizersKnowledgeItemSearch.new(current_organization, filter_params)
      paginated_results ||= paginate(query.query.sort_by_publish_date(sort_dir || :desc))
      total_size = query.query.size
      {
        list: paginated_results,
        total: total_size
      }
    end

    def fetch_news_data
      query = Decidim::Volunteering::News::OrganizationSearchPublishedNews.new(current_organization, filter_params)
      paginated_results ||= paginate(query.query.sort_by_publish_date(sort_dir || :desc))
      total_size = query.query.size
      {
        list: paginated_results,
        total: total_size
      }
    end

    def fetch_institutions_data
      query = Decidim::Volunteering::Institutions::InstitutionOrganizationActive.new(current_organization, filter_params)
      paginated_results ||= paginate(query.query.sort_by_publish_date(sort_dir || :desc))
      total_size = query.query.size
      {
        list: paginated_results,
        total: total_size
      }
    end
  end
end
