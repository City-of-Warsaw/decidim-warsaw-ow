# frozen_string_literal: true

module Decidim
  module RestApi
    module Statistics
      # Counts offers published for the first time. The offer keeps no status history and
      # last_activated_at is overwritten by every approval, so the offers already counted are kept in a register.
      class PublishedOffers
        def initialize(organization)
          @organization = organization
        end

        # Main offers activated since the given time that are not in the register yet.
        def unregistered(since)
          Decidim::Volunteering::Offer
            .where(organization: @organization, decidim_volunteering_offer_parent_id: nil)
            .where(last_activated_at: since..)
            .where.not(id: register.select(:offer_id))
        end

        def register!(since)
          unregistered(since).pluck(:id, :last_activated_at).each do |offer_id, activated_at|
            register.create!(offer_id:, published_on: day_of(activated_at))
          end
        end

        # pending_since - when given, offers activated since that time and not registered yet are included.
        def new_on(day, pending_since: nil)
          count = register.where(published_on: day).count
          count += pending_days(pending_since).count(day) if pending_since
          count
        end

        # The last frozen cumulative value plus the offers published after it.
        # The values reported before daily counting started are the baseline and are never recalculated.
        def cumulative_on(day, pending_since: nil)
          baseline = StatisticsSnapshot.where(organization: @organization)
                                       .where(day: ...day)
                                       .where.not(offers_published_cumulative: nil)
                                       .order(day: :desc).first
          published = register.where.not(published_on: nil).where(published_on: ..day)
          published = published.where("published_on > ?", baseline.day) if baseline
          count = (baseline&.offers_published_cumulative || 0) + published.count
          count += pending_days(pending_since).count { |pending_day| pending_day <= day } if pending_since
          count
        end

        private

        def register
          StatisticsPublishedOffer.where(organization: @organization)
        end

        def pending_days(since)
          @pending_days ||= unregistered(since).pluck(:last_activated_at).map { |activated_at| day_of(activated_at) }
        end

        def day_of(time)
          time.in_time_zone(@organization.time_zone).to_date
        end
      end
    end
  end
end
