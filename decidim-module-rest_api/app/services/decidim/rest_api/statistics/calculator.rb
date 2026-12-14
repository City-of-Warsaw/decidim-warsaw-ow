# frozen_string_literal: true

module Decidim
  module RestApi
    module Statistics
      # Calculates the statistics of one organization for one day, in the organization time zone.
      #
      # Metrics derived from timestamps can be calculated for any day. Metrics that depend on a status
      # without history can only be read at the moment of the calculation, so they are returned as nil
      # unless current_states is set.
      class Calculator
        VOLUNTEER_ROLE = "vplat_volunteer"
        COORDINATOR_ROLE = "vplat_organizer"
        CURRENT_STATE_METRICS = [
          :coordinators_total, :organizers_total, :organizers_with_active_offers, :offers_active,
          :events_active, :events_archived, :offer_events_active, :offer_events_finished
        ].freeze

        # current_states - read the status based metrics, valid only for the current or the just finished day.
        # pending_since  - include offers activated since that time that the daily job has not registered yet.
        def initialize(organization, day, current_states: false, pending_since: nil)
          @organization = organization
          @day = day
          @current_states = current_states
          @pending_since = pending_since
          @day_start = day.in_time_zone(organization.time_zone)
          @day_end = (day + 1).in_time_zone(organization.time_zone)
        end

        def call
          timestamp_metrics.merge(current_state_metrics)
        end

        private

        def timestamp_metrics
          {
            users_total: existing_users.count,
            volunteers_total: with_role(existing_users, VOLUNTEER_ROLE).count,
            organizers_active: active_organizers.count,
            offers_published_cumulative: published_offers.cumulative_on(@day, pending_since: @pending_since),
            users_new: confirmed_users.count,
            volunteers_new: with_role(confirmed_users, VOLUNTEER_ROLE).count,
            coordinators_new: with_role(confirmed_users, COORDINATOR_ROLE).count,
            organizers_new: confirmed_organizers.count,
            offers_new: created(Decidim::Volunteering::Offer.where(organization: @organization, decidim_volunteering_offer_parent_id: nil)).count,
            offers_published_new: published_offers.new_on(@day, pending_since: @pending_since),
            events_new: created(events).count,
            offer_events_new: created(offer_events).count
          }
        end

        def current_state_metrics
          return CURRENT_STATE_METRICS.index_with(nil) unless @current_states

          {
            coordinators_total: with_role(users.where(deleted_at: nil).where.not(confirmed_at: nil), COORDINATOR_ROLE).count,
            organizers_total: institutions.active.where("status <> 'new' OR #{coordinator_exists}").count,
            organizers_with_active_offers: Decidim::Volunteering::Institutions::OrganizersWithActiveOffers.new(@organization).query.count,
            offers_active: Decidim::Volunteering::Offers::OrganizationActiveOffers.new(@organization, @day).query.count,
            events_active: events.event_status_active.count,
            events_archived: events.event_status_archived.count,
            offer_events_active: offer_events.where(status: %w(upcoming in_progress)).count,
            offer_events_finished: offer_events.status_finished.count
          }
        end

        def users
          Decidim::User.where(organization: @organization)
        end

        # Only confirmed accounts are counted: an account that is not confirmed within 24 hours is deleted for good.
        # A deleted account keeps its row, deleted_at and the volunteer role, so the count is exact for any day.
        def existing_users
          users.where(confirmed_at: ...@day_end).where("decidim_users.deleted_at IS NULL OR decidim_users.deleted_at >= ?", @day_end)
        end

        # Accounts confirmed for the first time during the day. Devise overwrites confirmed_at when a changed
        # e-mail address is confirmed. A first confirmation always follows the registration within the 24 hour
        # cleanup window, so a later one is a changed address and not a new account.
        def confirmed_users
          users.where(confirmed_at: @day_start...@day_end)
               .where("decidim_users.confirmed_at - decidim_users.created_at < INTERVAL '2 days'")
        end

        def with_role(scope, role)
          scope.where("decidim_users.roles @> ARRAY[?]::varchar[]", role)
        end

        # Editing an organizer creates a working copy with parent_id set, only main records are counted.
        def institutions
          Decidim::Volunteering::Institutions::Institution.where(organization: @organization).main_institutions
        end

        # Verified organizers with a confirmed coordinator account, with and without offers.
        # The conditions repeat scripts/statistics/active_orgnizers.sql, which produced the values
        # reported before daily counting started. Keep both in sync.
        def active_organizers
          institutions
            .where(created_at: ...@day_end)
            .where("deleted_at IS NULL OR deleted_at >= ?", @day_end)
            .where.not("status = 'deleted' AND deleted_at IS NULL")
            .where(<<~SQL.squish)
              status NOT IN ('new', 'deleted', 'draft', 'rejected', 'requires_validation')
              OR (status IN ('rejected', 'requires_validation') AND verified_at IS NOT NULL)
            SQL
            .where(coordinator_exists)
        end

        # Organizers whose first coordinator account was confirmed during the day. The organizer is created
        # together with that account and is deleted with it when the account is not confirmed within 24 hours,
        # so it is counted on the day of the confirmation, like the account itself.
        def confirmed_organizers
          institutions
            .where.not(status: :draft)
            .where(created_at: (@day_start - 2.days)...@day_end)
            .where(coordinator_exists("decidim_users.confirmed_at >= ? AND decidim_users.confirmed_at < ?", @day_start, @day_end))
            .where.not(coordinator_exists("decidim_users.confirmed_at < ?", @day_start))
        end

        # SQL condition: the organizer has a coordinator account matching the given condition.
        def coordinator_exists(condition = "decidim_users.confirmed_at IS NOT NULL", *binds)
          ActiveRecord::Base.sanitize_sql([<<~SQL.squish, *binds])
            EXISTS (
              SELECT 1
              FROM decidim_volunteering_user_additional_data additional_data
              JOIN decidim_users ON decidim_users.id = additional_data.decidim_user_id
              WHERE additional_data.volunteering_institution_id = decidim_volunteering_institutions.id
                AND #{condition}
            )
          SQL
        end

        def events
          Decidim::Volunteering::Event.where(organization: @organization)
        end

        def offer_events
          Decidim::Volunteering::Offers::OfferEvent.joins(:offer).where(decidim_volunteering_offers: { organization_id: @organization.id })
        end

        def created(scope)
          scope.where(created_at: @day_start...@day_end)
        end

        def published_offers
          @published_offers ||= PublishedOffers.new(@organization)
        end
      end
    end
  end
end
