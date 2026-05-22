# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module Overrides
      module GusBir1
        extend ActiveSupport::Concern
        included do

          def savon_client_publ
            @savon_client_publ ||= Savon.client(savon_options(publ: true).merge(adapter: :net_http))
          end

          def savon_client
            @savon_client ||= Savon.client(savon_options.merge(adapter: :net_http))
          end
        end
      end
    end
  end
end
