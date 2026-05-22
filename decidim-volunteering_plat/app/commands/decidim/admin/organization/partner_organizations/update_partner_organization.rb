# frozen_string_literal: true

module Decidim
  module Admin
    module Organization
      module PartnerOrganizations
        class UpdatePartnerOrganization < Decidim::Commands::UpdateResource

          fetch_form_attributes :name

          alias result resource
        end
      end
    end
  end
end
