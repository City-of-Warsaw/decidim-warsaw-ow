# frozen_string_literal: true

module Decidim
  module Admin
    module Officializations
      module UpdateAccountFormHelper
        include Decidim::Volunteering::ApplicationHelper

        def blank_language
          @blank_language ||= Decidim::Volunteering::Accounts::LanguageForm.new
        end

        def languages
          @languages ||= language_level_select_options
        end

        def language_levels
          @language_levels ||= proficiency_level_select_options
        end

        def partner_organizations
          @partner_organizations ||= Decidim::Volunteering::ActivePartnerOrganizations.new(current_organization).query
        end

        def partner_organizations_select_options
          partner_organizations.collect { |partner| [partner.name, partner.id]}
        end

        def select_languages
          language_level_select_options
        end

        def select_language_levels
          proficiency_level_select_options
        end
      end
    end
  end
end
