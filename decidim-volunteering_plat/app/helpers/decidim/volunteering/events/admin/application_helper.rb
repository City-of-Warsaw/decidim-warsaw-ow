# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module ApplicationHelper

          def disable_field(event, params)
            event.in_progress? && [:edit, :update].include?(params[:action].to_sym)
          end

          def tabs_id_for_event_sponsorship(sponsorship)
            "event_sponsorship_#{sponsorship.to_param}"
          end

          def sponsorship_options
            options = [
              [
                "",
                I18n.t("decidim.volunteering.events.admin.event.sponsorship_type.none")
              ]
            ]

            options + Decidim::Volunteering::Event::SPONSORSHIP.keys.map do |key|
              [
                key.to_s,
                I18n.t(key.to_s, scope: "decidim.volunteering.events.sponsorship_type")
              ]
            end
          end
        end
      end
    end
  end
end
