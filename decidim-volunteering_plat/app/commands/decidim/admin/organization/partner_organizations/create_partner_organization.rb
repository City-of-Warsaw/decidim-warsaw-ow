# frozen_string_literal: true

module Decidim
  module Admin
    module Organization
      module PartnerOrganizations
        class CreatePartnerOrganization < Decidim::Command

          def initialize(form)
            @form = form
          end

          def call
            return broadcast(:invalid) if @form.invalid?

            transaction do
              create_partner_organization!
            end

            broadcast(:ok, @form.organization)
          end

          private

          def create_partner_organization!
            Decidim.traceability.create!(Decidim::Volunteering::PartnerOrganization, @form.current_user, attributes)
          end

          def attributes
            {
              name: @form.name,
              organization: @form.current_organization,
            }
          end
        end
      end
    end
  end
end
