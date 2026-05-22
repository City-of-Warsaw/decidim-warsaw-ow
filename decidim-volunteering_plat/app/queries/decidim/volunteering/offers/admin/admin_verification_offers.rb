# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class AdminVerificationOffers < Query

          def self.query
            new.query
          end

          def query
            Decidim::Volunteering::Offer
              .where(status: %w(changes_required published_changes_required verifying published_verifying))
              .joins(<<~SQL)
                LEFT JOIN LATERAL (
                  SELECT parent_offer.submission_date, parent_offer.verified_at
                  FROM decidim_volunteering_offers parent_offer
                  WHERE parent_offer.decidim_volunteering_offer_parent_id = decidim_volunteering_offers.id
                    AND parent_offer.status = 'revision'
                  ORDER BY parent_offer.submission_date DESC NULLS LAST, parent_offer.id DESC
                  LIMIT 1
                ) revision ON TRUE
              SQL
              .order(Arel.sql("COALESCE(revision.submission_date, decidim_volunteering_offers.submission_date, decidim_volunteering_offers.verified_at) ASC"))
          end
        end
      end
    end
  end
end
