# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class CoordinatorInvitationMailer < Decidim::ApplicationMailer

          def invitation_email(invitation:, user:)
            with_user(user) do
              @user = user
              @invitation = invitation
              @institution = invitation.institution
              @invited_by = invitation.invited_by
              @organization = @institution.organization || @invited_by.organization
              @registration_url = generate_coordinator_registration_url

              # Force Polish locale
              original_locale = I18n.locale
              I18n.locale = :pl
              
              begin
                @institution_name_translated = institution_name_translated
                @organization_name_translated = organization_name_translated

                mail(
                  to: @invitation.email,
                  subject: I18n.t(
                    "decidim.volunteering.admin.coordinator_invitation_mailer.subject",
                    organization_name: @organization_name_translated,
                    institution_name: @institution_name_translated
                  )
                )
              ensure
                I18n.locale = original_locale
              end
            end
          end

          private

          def institution_name_translated
            name = @institution.name
            return name unless name.is_a?(Hash)

            name["pl"] || name["en"] || name.values.first
          end

          def organization_name_translated
            name = @organization.name
            return name unless name.is_a?(Hash)

            name["pl"] || name["en"] || name.values.first
          end

          def locale_for_user_or_organization
            @user&.locale || @organization&.default_locale || :pl
          end

          def generate_coordinator_registration_url()
            path = Decidim::Volunteering::Registration::Engine.routes.url_helpers.organization_join_url(
              host: @organization.host
            )
            "#{path}?invitation_token=#{@invitation.invitation_token}"
          end
        end
      end
    end
  end
end
