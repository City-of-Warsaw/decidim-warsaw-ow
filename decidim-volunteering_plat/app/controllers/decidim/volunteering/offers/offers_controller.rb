# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OffersController < ApplicationController

        include FilterResource
        include FilterableResource
        include Decidim::VolunteeringPlat::Paginable
        include OffersFilteringHelper
        include Decidim::Volunteering::Offers::OffersSortable
        include Decidim::Volunteering::Offers::ApplicationHelper

        helper Decidim::Volunteering::Offers::ApplicationHelper
        helper Decidim::Volunteering::Offers::OfferHelper
        helper Decidim::Volunteering::Offers::OffersPathHelper
        helper Decidim::VolunteeringPlat::DateHelper
        helper OffersFilteringHelper

        attr_reader :offer

        helper_method :offers

        rescue_from ActiveRecord::RecordNotFound, with: :not_found

        def not_found
          render "not_found", status: :not_found
        end

        def show
          @offer ||= Decidim::Volunteering::Offer.find(params[:id])

          enforce_permission_to(:enter, :offer, offer: @offer)
          UpdateOfferVisitCount.call(params[:id])
        end

        def individuals
          @title = t("title", scope: "decidim.volunteering.offers.page.individuals")
          @query ||= Decidim::Volunteering::Offers::PublicIndividualsOffers.new(current_organization, filter_params)
          @offers ||= order(offers)
          @counters ||= counters(@query)
          @map_offers ||= geocoded_offers(OrganizationActiveOffersMap.new(@query.query).query)
          load_subscription_form
        end

        def groups
          @title = t("title", scope: "decidim.volunteering.offers.page.groups")
          @query ||= Decidim::Volunteering::Offers::PublicGroupsOffers.new(current_organization, filter_params)
          @offers ||= order(offers)
          @counters ||= counters(@query)
          @map_offers ||= geocoded_offers(OrganizationActiveOffersMap.new(@query.query).query)
          load_subscription_form
        end

        private

        def load_subscription_form
          if current_user
            # Check if user already has an active subscription
            subscriber = Decidim::Volunteering::Offers::OfferSubscriber.find_by(user: current_user)
            @existing_subscription = subscriber&.offer_subscription&.confirmed_at.present? ? subscriber.offer_subscription : nil
            
            if @existing_subscription
              # Load existing subscription data for editing
              @offers_subscription_form = form(OffersSubscriptionForm).from_model(@existing_subscription)
            else
              # New subscription with prefilled email
              @offers_subscription_form = form(OffersSubscriptionForm).from_params({email: current_user.email})
            end
          else
            # Non-logged user - new subscription
            @offers_subscription_form = form(OffersSubscriptionForm).from_params({})
          end
        end

        def offers
          @offers ||= paginate(@query.query)
        end

        def counters(query)
          @counters = Decidim::Volunteering::Offers::OffersFilteringCounters.new(query).query
          @age_counters = get_age_counters(@counters[:age])
          @category_counters = get_category_counters(@counters[:category])
          @district_counters = get_district_counters(@counters[:district])
          @offer_type_counters = get_offer_type_counters(@counters[:offer_type])
          @format_type_counters = get_format_type_counters(@counters[:format_type])
          @recipient_counters = get_recipient_counters(@counters[:recipient])
        end

        def default_filter_params
          {
            category: [],
            age: nil,
            district: [],
            offer_type: [],
            format_type: [],
            recipient: []
          }
        end
      end
    end
  end
end
