# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class CoordinatorJoinedMailer < Decidim::ApplicationMailer

          helper TranslatableAttributes

          def notify_existing_coordinators(existing_coordinator, new_coordinator, institution)
            with_user(existing_coordinator) do
              @existing_coordinator = existing_coordinator
              @new_coordinator = new_coordinator
              @institution = institution
              @organization = institution.organization
              @new_coordinator_name = "#{new_coordinator.first_name} #{new_coordinator.last_name}"

              # Force Polish locale
              original_locale = I18n.locale
              I18n.locale = :pl

              begin
                @institution_name = translated_attribute(institution.name)

                subject = I18n.t("subject", scope: "decidim.volunteering.admin.coordinator_joined_mailer")

                mail(to: @existing_coordinator.email, subject:)
              ensure
                I18n.locale = original_locale
              end
            end
          end

        end
      end
    end
  end
end
