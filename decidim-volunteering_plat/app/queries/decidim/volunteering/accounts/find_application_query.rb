# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class FindApplicationQuery
        def initialize(application_id:, current_user:, current_organization:)
          @application_id = application_id
          @current_user = current_user
          @current_organization = current_organization
        end

        def call
          return nil unless application_id.present?

          application = base_query.find_by(id: application_id)
          return nil unless application
          return nil unless can_access_application?(application)

          application
        end

        private

        attr_reader :application_id, :current_user, :current_organization

        def base_query
          Decidim::Volunteering::Offers::OfferApplication
            .joins(:offer)
            .where(offer: { organization: current_organization })
        end

        def can_access_application?(application)
          # User can access application if:
          # 1. They are the applicant
          # 2. They have admin permissions
          
          return true if application.user == current_user
          return true if can_manage_offer?(application.offer)
          
          false
        end

        def can_manage_offer?(offer)
          # Check if user has management permissions for the offer
          # Currently only admin users can manage offers
          current_user&.admin?
        rescue
          false
        end
      end
    end
  end
end
