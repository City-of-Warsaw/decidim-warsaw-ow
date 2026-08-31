# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class VerificationOfferMailer < Decidim::ApplicationMailer
          helper TranslatableAttributes

          # Discard jobs when OfferApplication record is deleted before email is sent
          # This prevents ActiveJob::DeserializationError when applications are withdrawn
          rescue_from ActiveJob::DeserializationError do |exception|
            Rails.logger.error(
              "[DISCARDED_MAILER] VerificationOfferMailer " \
                "error=#{exception.message}"
            )

            Sentry.capture_exception(exception, extra: {
              mailer: "VerificationOfferMailer",
              discarded: true
            })
          end

          ## EMAIL_OFERTA_ZATWIERDZENIE_O
          def send_offer_approval_to_organizer(organizer, offer)
            @organizer = organizer
            @offer = offer
            @organization = offer.organization

            with_user(@organizer) do
              subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.organizer_offer_approval")

              mail(to: @organizer.email, subject:)
            end
          end

          ## EMAIL_OFERTA_USUNIECIE_O
          def send_offer_removal_to_organizer(organizer, offer)
            @organizer = organizer
            @offer = offer
            @organization = offer.organization

            with_user(@organizer) do
              subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.organizer_offer_removed")

              mail(to: @organizer.email, subject:)
            end
          end

          ## EMAIL_OFERTA_WSTRZYMANIE_O
          def send_offer_suspended_to_organizer(organizer, offer)
            @organizer = organizer
            @offer = offer
            @organization = offer.organization

            with_user(@organizer) do
              subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.organizer_offer_suspended")

              mail(to: @organizer.email, subject:)
            end
          end

          ## EMAIL_OFERTA_ORZUCENIE_O
          def send_unpublished_offer_removal_to_organizer(organizer, offer)
            @organizer = organizer
            @offer = offer
            @organization = offer.organization
            @offer_title = translated_attribute(offer.title)

            with_user(@organizer) do
              subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.organizer_unpublished_offer_removed")

              mail(to: @organizer.email, subject:)
            end
          end

          ## EMAIL_OFERTA_NOWA_A
          def send_new_offer_to_admin(admin, offer)
            @admin = admin
            @offer = offer
            @organization = offer.organization
            @institution_name = translated_attribute(offer.institution.name)
            @offer_title = translated_attribute(offer.title)

            subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.admin_new_offer")

            mail(to: @admin.email, subject:)
          end

          def send_new_application_to_organizer(organizer, offer_application)
            @organizer = organizer
            @offer_application = offer_application
            @offer = offer_application.offer
            @organization = @offer.organization
            @applicant_name = offer_application.full_name
            @admin_offer_url = decidim_admin_volunteering_offers.details_offer_url(@offer, host: @organization.host)

            with_user(@organizer) do
              @offer_title = offer_title_with_locale_fallback(@offer)
              subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.organizer_new_application")

              mail(to: @organizer.email, subject:)
            end
          end

          def send_application_status_changed_to_volunteer(offer_application)
            @offer_application = offer_application
            @offer = offer_application.offer
            @user = offer_application.user
            @organization = @offer.organization
            @application_status = offer_application.application_status

            with_user(@user) do
              @offer_title = offer_title_with_locale_fallback(@offer)
              subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.volunteer_application_status_changed")

              mail(to: @user.email, subject:)
            end
          end

          ## EMAIL_OFERTA_ANKIETA_O
          def send_new_survey_response_to_organizer(organizer, offer_survey)
            @organizer = organizer
            @offer_survey = offer_survey
            @offer = offer_survey.offer
            @organization = @offer.organization
            @admin_offer_url = decidim_admin_volunteering_offers.details_offer_url(@offer, host: @organization.host)

            with_user(@organizer) do
              @offer_title = offer_title_with_locale_fallback(@offer)
              subject = I18n.t("subject", scope: "decidim.volunteering.offers.admin.mailer.organizer_new_survey_response")

              mail(to: @organizer.email, subject:)
            end
          end

          def send_offer_update_reminder(organizer, offer)
            @organizer = organizer
            @offer = offer
            @organization = offer.organization

            with_user(@organizer) do
              @offer_title = translated_attribute(offer.title)

              subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.organizer_offer_update_reminder")

              mail(to: @organizer.email, subject:)
            end
          end

          ## EMAIL_OFERTA_BLISKI_KONIEC_O
          def send_recruitment_ending_soon_to_organizer(organizer, offer)
            @organizer = organizer
            @offer = offer
            @organization = offer.organization

            with_user(@organizer) do
              @offer_title = translated_attribute(offer.title)

              subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.organizer_recruitment_ending_soon")

              mail(to: @organizer.email, subject:)
            end
          end

          ## EMAIL_OFERTA_POCHWALA_W
          def send_rate_organizer_reminder_to_volunteer(offer_application)
            @offer_application = offer_application
            @offer = offer_application.offer
            @user = offer_application.user
            @organization = @offer.organization

            with_user(@user) do
              @offer_title = offer_title_with_locale_fallback(@offer)

              subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.volunteer_rate_organizer_reminder")

              mail(to: @user.email, subject:)
            end
          end

          private

          # Returns the offer title in the current locale, falling back to Polish
          # when the current locale translation is missing or empty.
          # Polish title is mandatory, so it is always a safe fallback.
          def offer_title_with_locale_fallback(offer)
            translated_attribute(offer.title).presence || offer.title["pl"].to_s
          end
        end
      end
    end
  end
end
