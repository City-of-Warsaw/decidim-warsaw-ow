# frozen_string_literal: true

require "decidim/volunteering_plat/version"
require "decidim/volunteering_plat/admin"
require "decidim/volunteering_plat/engine"
require "decidim/volunteering_plat/admin_engine"
require "decidim/volunteering/core"
require "decidim/volunteering/accounts"
require "decidim/volunteering/events"
require "decidim/volunteering/news"
require "decidim/volunteering/offers"
require "decidim/volunteering/knowledge_base"
require "decidim/volunteering/registration"
require "decidim/volunteering/document_generator"
require "decidim/volunteering/utils"
require "decidim/volunteering/multi_factor_auth"
require "decidim/cms/navigations"
require "decidim/admin/officializations"
require "decidim/admin/organization"
require "decidim/volunteering/institutions"
require "decidim/volunteering/migration"

module Decidim
  # This namespace holds the logic of the `VolunteeringPlat` platform.
  module VolunteeringPlat
    ROLES = %w(vplat_organizer vplat_partner vplat_volunteer).freeze
    # Resolves the expected value and type given the simple name of the role
    def self.role(name)
      name = "vplat_#{name}" unless name.starts_with?("vplat")
      (ROLES & [name.to_s]).first || raise(ArgumentError)
    end
  end
end
