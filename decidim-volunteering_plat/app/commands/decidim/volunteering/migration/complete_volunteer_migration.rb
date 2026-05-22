# frozen_string_literal: true

module Decidim
  module Volunteering
    module Migration
      class CompleteVolunteerMigration < Decidim::Command
        def initialize(form, user)
          @form = form
          @user = user
        end

        def call
          return broadcast(:invalid) if form.invalid?
          return broadcast(:invalid) unless user.volunteering_user_additional_data&.migrated?

          transaction do
            update_user_tos_acceptance
            update_user_additional_data
            send_guardian_consent_email if needs_guardian_consent?
            subscribe_to_bulletin_list
          end

          # If user is minor, return special status to trigger logout
          if is_minor_requiring_guardian_consent?
            broadcast(:minor_pending_consent)
          else
            broadcast(:ok)
          end
        rescue ActiveRecord::RecordInvalid => e
          Rails.logger.error "CompleteVolunteerMigration failed: #{e.message}"
          broadcast(:invalid)
        end

        private

        attr_reader :form, :user

        def consents
          return { rodo: @form.rodo, presidential_agreement: @form.presidential_agreement } if form.is_adult?

          {
            rodo_non_adult: @form.rodo_non_adult,
            rodo_2_non_adult: @form.rodo_2_non_adult,
            presidential_agreement_non_adult: @form.presidential_agreement_non_adult,
          }
        end

        def given_consents
          (consents || {}).transform_values { |value| value == true ? Time.zone.now.to_i : nil }
        end

        def update_user_tos_acceptance
          user.update!(
            accepted_tos_version: user.organization.tos_version
          )
        end

        def update_user_additional_data
          user.volunteering_user_additional_data.update!(
            first_name: form.first_name,
            last_name: form.last_name,
            is_adult: form.is_adult,
            registered_as_adult: form.is_adult,
            migrated: false,
            guardian_consent_email: form.guardian_consent_email,
            given_consents:
          )
        end

        def needs_guardian_consent?
          !form.is_adult && form.guardian_consent_email.present?
        end

        def is_minor_requiring_guardian_consent?
          !form.is_adult
        end

        def send_guardian_consent_email
          # Tworzę token do potwierdzenia przez opiekuna
          token = generate_guardian_consent_token

          user.volunteering_user_additional_data.update!(
            guardian_consent_confirmation_token: token,
            guardian_consent_confirmation_sent: Time.current
          )

          # Send confirmation email to the guardian using the existing mailer
          Decidim::Volunteering::Registration::VolunteerRegistrationGuardianMailer
            .confirmation_email(
              guardian_email: form.guardian_consent_email,
              user: user,
              token: token,
              organization: user.organization,
              first_name: form.first_name,
              last_name: form.last_name
            ).deliver_later
        end

        def generate_guardian_consent_token
          SecureRandom.urlsafe_base64(32)
        end

        def subscribe_to_bulletin_list
          # Check if user consented to newsletter
          # For adults: check form.rodo
          # For minors: check form.rodo_2_non_adult (guardian's consent for child's newsletter)
          should_subscribe = if form.is_adult == false
            form.respond_to?(:rodo_2_non_adult) && form.rodo_2_non_adult
          else
            form.respond_to?(:rodo) && form.rodo
          end

          return unless should_subscribe

          list_name = "Lista Wolontariuszy"
          list = Decidim::Bulletin::List.find_by(
            name: list_name,
            organization: user.organization
          )

          if list
            Decidim::Bulletin::BulletinListSubscriptionService.new.subscribe_user_to_list(user, list)
            Rails.logger.info "User #{user.id} subscribed to bulletin list '#{list_name}' during volunteer migration"
          else
            Rails.logger.warn "Bulletin list '#{list_name}' not found for organization #{user.organization.id}"
          end
        rescue => e
          Rails.logger.error "Failed to subscribe user to bulletin list during volunteer migration: #{e.message}"
        end
      end
    end
  end
end
