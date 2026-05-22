# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferBaseInfoCell < Decidim::ViewModel

        include Decidim::VolunteeringPlat::DateHelper
        include Decidim::Volunteering::Offers::OffersPathHelper

        def institution
          model.institution
        end

        def institution_path
          decidim_volunteering_institutions.institution_path(institution)
        end

        def displays
          model.visits
        end

        def formatted_street
          street = "#{model.address_street} #{model.address_number}"
          if model.address_premises.present?
            street += "/#{model.address_premises}"
          end
          street
        end

        def multiple_districts?
          model.districts.compact_blank.size > 1
        end

        def remain_time_in_days
          dates_diff_in_days_from_now(model.visibility_end_date)
        end

        def remaining_time_translation_key

          days_diff = remain_time_in_days

          if days_diff < 0
            "expired"
          elsif days_diff == 0
            "today"
          else
            "days"
          end
        end

        def offer_recipients
          return I18n.t("decidim.volunteering.offers.offer_recipients_type.individuals") if model.individual_offer?

          I18n.t("decidim.volunteering.offers.offer_recipients_type.groups")
        end
      end
    end
  end
end
