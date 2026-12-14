# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      class StatisticsSnapshotSerializer
        # Field names in the response, in Polish like the rest of the API
        NAMES = {
          "users_total" => "konta_lacznie",
          "volunteers_total" => "wolontariusze_lacznie",
          "coordinators_total" => "koordynatorzy_lacznie",
          "organizers_total" => "organizatorzy_lacznie",
          "organizers_active" => "organizatorzy_aktywni",
          "organizers_with_active_offers" => "organizatorzy_z_aktywnymi_ofertami",
          "offers_active" => "oferty_aktywne",
          "offers_published_cumulative" => "oferty_opublikowane_narastajaco",
          "events_active" => "wydarzenia_aktywne",
          "events_archived" => "wydarzenia_zarchiwizowane",
          "offer_events_active" => "wydarzenia_ofert_aktywne",
          "offer_events_finished" => "wydarzenia_ofert_zakonczone",
          "users_new" => "konta_nowe",
          "volunteers_new" => "wolontariusze_nowi",
          "coordinators_new" => "koordynatorzy_nowi",
          "organizers_new" => "organizatorzy_nowi",
          "offers_new" => "oferty_nowe",
          "offers_published_new" => "oferty_opublikowane_nowe",
          "events_new" => "wydarzenia_nowe",
          "offer_events_new" => "wydarzenia_ofert_nowe"
        }.freeze

        def serialize(snapshot)
          {
            data: snapshot.day.iso8601,
            # The current day is calculated on request and still changes until it is frozen after midnight.
            wstepne: snapshot.new_record?
          }.merge(StatisticsSnapshot::METRICS.to_h { |metric| [NAMES.fetch(metric), snapshot[metric]] })
        end
      end
    end
  end
end
