# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      module Events
        class EventQuery < Decidim::Query

          attr_reader :id

          def initialize(id)
            @id = id
          end

          def query
            Decidim::Volunteering::Event.where(id:, event_status: Decidim::Volunteering::Event::EVENT_STATUS_ACTIVE)
                                        .where("registration_start_date <= :current_date AND registration_end_date >= :current_date", current_date: Time.zone.now)
                                        .first!
          end

          def self.for(id)
            new(id).query
          end
        end
      end
    end
  end
end
