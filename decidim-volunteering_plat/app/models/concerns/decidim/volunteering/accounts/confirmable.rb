# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module Confirmable
        extend ActiveSupport::Concern

        included do
          def confirmed?
            return confirmed_at.present? && additional_data.guardian_consent_confirmation_date.present? if volunteer? && additional_data&.guardian_consent_email.present?

            !!confirmed_at
          end

          def send_confirmation_instructions
            generate_confirmation_token! unless @raw_confirmation_token

            opts = pending_reconfirmation? ? { to: unconfirmed_email } : {}
            send_devise_notification(:confirmation_instructions, @raw_confirmation_token, opts) if !confirmed_at || pending_reconfirmation?

            if volunteer? && additional_data.present?

              generate_guardian_consent_confirmation_token! unless @raw_guardian_consent_confirmation_token

              guardian_consent_unconfirmed = additional_data.guardian_consent_confirmation_date.blank? && additional_data.guardian_consent_confirmation_token.present?

              if guardian_consent_unconfirmed
                Decidim::Volunteering::Registration::VolunteerRegistrationGuardianMailer.confirmation_email(
                  guardian_email: additional_data.guardian_consent_email,
                  user: self,
                  token: additional_data.guardian_consent_confirmation_token,
                  organization:,
                  first_name: additional_data.first_name,
                  last_name: additional_data.last_name
                ).deliver_later
              end
            end
          end

          def generate_guardian_consent_confirmation_token!
            generate_guardian_consent_confirmation_token && additional_data.save(validate: false)
          end

          def generate_guardian_consent_confirmation_token
            if additional_data.guardian_consent_confirmation_token && !guardian_consent_confirmation_period_expired?
              @raw_guardian_consent_confirmation_token = additional_data.guardian_consent_confirmation_token
            else
              additional_data.guardian_consent_confirmation_token = @raw_guardian_consent_confirmation_token = ::Devise.friendly_token
              additional_data.guardian_consent_confirmation_sent = Time.now.utc
            end
          end

          def guardian_consent_confirmation_period_expired?
            self.class.confirm_within && additional_data&.guardian_consent_confirmation_sent.present? && (Time.now.utc > additional_data.guardian_consent_confirmation_sent.utc + self.class.confirm_within)
          end
        end
      end
    end
  end
end
