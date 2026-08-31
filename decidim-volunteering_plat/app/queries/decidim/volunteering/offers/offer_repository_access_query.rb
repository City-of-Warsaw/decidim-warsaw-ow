# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferRepositoryAccessQuery
        def self.accessible_for?(application:, share_config:)
          new(application: application, share_config: share_config).accessible?
        end

        def self.recipients_for(offer:, share_config:)
          new(offer: offer, share_config: share_config).recipients
        end

        def initialize(application: nil, offer: nil, share_config:)
          @application = application
          @offer = offer || application&.offer
          @share_config = share_config.with_indifferent_access
        end

        def accessible?
          return false if application.blank?
          return false unless application.application_status == "accepted"

          case share_config[:share]
          when Enums::OfferRepositoryShareOption::NONE
            false
          when Enums::OfferRepositoryShareOption::ALL
            true
          when Enums::OfferRepositoryShareOption::NARROW
            positions_match? && task_teams_match? && tags_match?
          else
            false
          end
        end

        def recipients
          return Decidim::User.none if offer.blank?
          return Decidim::User.none if share_config[:share] == Enums::OfferRepositoryShareOption::NONE

          accepted_applications = Decidim::Volunteering::Offers::OfferApplication
                                  .where(offer: offer, application_status: "accepted")
                                  .includes(:offer_application_tags, :positions, :offer_application_positions)

          matching_applications = accepted_applications.select do |accepted_application|
            self.class.accessible_for?(application: accepted_application, share_config: share_config)
          end

          Decidim::User.where(id: matching_applications.map(&:decidim_user_id).uniq)
        end

        private

        attr_reader :application, :offer, :share_config

        def positions_match?
          position_ids = normalized_ids(share_config[:position_ids])

          return true if position_ids.empty?

          application.positions.pluck(:id).intersect?(position_ids)
        end

        def task_teams_match?
          task_team_ids = normalized_ids(share_config[:task_team_ids])

          return true if task_team_ids.empty?

          application.task_teams_for(offer).pluck(:id).intersect?(task_team_ids)
        end

        def tags_match?
          tag_ids = normalized_ids(share_config[:offer_tag_ids])
          return true if tag_ids.empty?

          application_tag_ids = application.offer_application_tags.pluck(:decidim_volunteering_offer_tag_id)
          application_tag_ids.intersect?(tag_ids)
        end

        def normalized_ids(ids)
          Array(ids).compact_blank.map(&:to_i)
        end
      end
    end
  end
end
