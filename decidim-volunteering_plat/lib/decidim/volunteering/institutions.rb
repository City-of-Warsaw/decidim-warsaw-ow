# frozen_string_literal: true

require "decidim/volunteering/institutions/admin"
require "decidim/volunteering/institutions/engine"
require "decidim/volunteering/institutions/admin_engine"

module Decidim
  module Volunteering
    module Institutions
      class << self
        def config = self

        def configure
          yield self
        end

        def cyclic_verification_days
          return @cyclic_verification_days if defined?(@cyclic_verification_days)

          Decidim::Env.new("INSTITUTION_CYCLIC_VERIFICATION_DAYS", 180).to_i.days
        end

        def cyclic_verification_days=(value)
          @cyclic_verification_days = value
        end
      end
    end
  end
end
