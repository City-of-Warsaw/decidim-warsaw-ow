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

    mattr_accessor :mailer_reply, default: Decidim::Env.new("DECIDIM_MAILER_REPLY", "").to_s

    mattr_accessor :gus_client_key, default: Decidim::Env.new("GUS_API_CLIENT_KEY", "abcde12345abcde12345")

    mattr_accessor :gus_production_mode, default: Decidim::Env.new("GUS_API_PRODUCTION", false)

    mattr_accessor :institutions_cyclic_verification_days, default: Decidim::Env.new("INSTITUTION_CYCLIC_VERIFICATION_DAYS", 180).to_i

    mattr_accessor :matomo_site_id, default: Decidim::Env.new("MATOMO_SITE_ID", "")

    mattr_accessor :matomo_tag_manager_id, default: Decidim::Env.new("MATOMO_TAG_MANAGER_ID", 180)

    mattr_accessor :matomo_url, default: Decidim::Env.new("MATOMO_HOST_URL", 180)

    mattr_accessor :news_news_max_days_in_trash, default: Decidim::Env.new("NEWS_MAX_DAYS_IN_TRASH", 60).to_i

    mattr_accessor :nominatim_user_agent, default: Decidim::Env.new("NOMINATIM_USER_AGENT", "").to_s

    mattr_accessor :registration_volunteer_disabled, default: Decidim::Env.new("VOLUNTEER_REGISTRATION_DISABLED", false).to_boolean_string

    mattr_accessor :sentry_dsn, default: Decidim::Env.new("SENTRY_DSN", "").to_s

    mattr_accessor :sentry_profiles_sample_rate, default: Decidim::Env.new("SENTRY_PROFILES_SAMPLE_RATE", 1).to_i

    mattr_accessor :sentry_traces_sample_rate, default: Decidim::Env.new("SENTRY_TRACES_SAMPLE_RATE", 1).to_i

    # Resolves the expected value and type given the simple name of the role
    def self.role(name)
      name = "vplat_#{name}" unless name.starts_with?("vplat")
      (ROLES & [name.to_s]).first || raise(ArgumentError)
    end
  end
end
