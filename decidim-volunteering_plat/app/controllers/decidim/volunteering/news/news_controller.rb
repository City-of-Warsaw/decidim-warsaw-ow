# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      class NewsController < ApplicationController
        include ParticipatorySpaceContext
        include Decidim::VolunteeringPlat::Paginable

        helper Decidim::Volunteering::News::NewsHelper
        helper Decidim::Volunteering::Offers::OffersPathHelper
        helper_method :news_list

        def show
          @news ||= Decidim::Volunteering::News::News.find_by(slug: params[:id])
          @offers ||= Decidim::Volunteering::Offers::OrganizationExpiringOffers.new(current_organization).query
          enforce_permission_to(:enter, :news, news: @news)
        end

        def per_page = 9

        private

        def news_list
          @news_list ||= paginate(Decidim::Volunteering::News::OrganizationNews.for(current_organization))
        end
      end
    end
  end
end
