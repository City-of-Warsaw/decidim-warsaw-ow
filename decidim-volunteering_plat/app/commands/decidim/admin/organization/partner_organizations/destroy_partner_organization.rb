# frozen_string_literal: true

module Decidim
  module Admin
    module Organization
      module PartnerOrganizations
        class DestroyPartnerOrganization < Decidim::Command

          def initialize(partner_organization)
            @partner_organization = partner_organization
          end

          def call
            return broadcast(:invalid) if @partner_organization.users.any?

            transaction do
              @partner_organization.deleted_at = Time.zone.now
              @partner_organization.save!
            end

            broadcast(:ok)
          end
        end
      end
    end
  end
end
