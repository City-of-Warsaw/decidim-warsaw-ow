# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      class NewsController < ApplicationController
        include ParticipatorySpaceContext
        include Decidim::VolunteeringPlat::Paginable

        helper Decidim::Volunteering::News::NewsHelper
        helper Decidim::Volunteering::Offers::OffersPathHelper
        helper_method :news_list, :highlighted_news

        def show
          @news ||= Decidim::Volunteering::News::News.find_by(slug: params[:id])
          @offers ||= Decidim::Volunteering::Offers::OrganizationExpiringOffers.new(current_organization).query
          enforce_permission_to(:enter, :news, news: @news)
        end

        def per_page = 9

        # News is not rendered inside a participatory space. Decidim 0.32 layouts
        # call this helper, and the concern raises unless it is implemented.
        def current_participatory_space
          nil
        end

        private

        def news_list
          @news_list ||= paginate(regular_news)
        end

        def regular_news
          collection = Decidim::Volunteering::News::OrganizationNews.for(current_organization)
          ids = visible_highlighted_news.map(&:id)
          ids.any? ? collection.where.not(id: ids) : collection
        end

        def highlighted_news
          return [] unless first_page?

          visible_highlighted_news
        end

        def visible_highlighted_news
          @visible_highlighted_news ||= Decidim::Volunteering::News::OrganizationNews.new(current_organization).highlighted
        end

        def first_page?
          params[:page].blank? || params[:page].to_i <= 1
        end
      end
    end
  end
end
