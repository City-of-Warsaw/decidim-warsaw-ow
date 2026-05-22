# frozen_string_literal: true

require "decidim/volunteering/institutions/admin"
require "decidim/volunteering/institutions/engine"
require "decidim/volunteering/institutions/admin_engine"

module Decidim
  module Volunteering
    module Institutions
      include ActiveSupport::Configurable

      config_accessor :cyclic_verification_days do
        Decidim::Env.new("INSTITUTION_CYCLIC_VERIFICATION_DAYS", 180).to_i.days
      end
    end
  end
end
