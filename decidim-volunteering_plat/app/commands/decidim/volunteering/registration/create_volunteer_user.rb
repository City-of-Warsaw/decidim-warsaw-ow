# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class CreateVolunteerUser < Decidim::Command

        include Decidim::VolunteeringPlat::DataFormattingHelper

        include UserCreator

        def initialize(form)
          @form = form
          form.name = form.first_name
        end

        def call
          if form.invalid?
            Rails.logger.warn("[CreateVolunteerUser] Form validation failed for email #{form.email || 'unknown'}")
            Rails.logger.warn("[CreateVolunteerUser] Errors: #{form.errors.full_messages.join(', ')}")

            user = User.has_pending_invitations?(form.current_organization.id, form.email)
            user.invite!(user.invited_by) if user
            return broadcast(:invalid)
          end

          transaction do
            create_user
            create_user_additional_data
            handle_guardian_consent if needs_guardian_consent?
            subscribe_to_bulletin_list
          end

          broadcast(:ok, @user)
        rescue ActiveRecord::RecordInvalid => e
          Rails.logger.error("[CreateVolunteerUser] ActiveRecord validation failed: #{e.message}")
          Rails.logger.error("[CreateVolunteerUser] Record errors: #{e.record.errors.full_messages.join(', ')}") if e.record
          broadcast(:invalid)
        end

        def create_user_additional_data
          base_attributes = {
            first_name: form.first_name,
            last_name: form.last_name,
            user: @user,
            organization: form.current_organization,
            given_consents:
          }
          @user_additional = Decidim::Volunteering::Accounts::UserAdditionalData.create!(
            base_attributes.merge(additional_attributes),
          )
        end

        private

        def additional_attributes
          attributes = {
            is_adult: form.is_adult,
            registered_as_adult: form.is_adult
            # pesel: !form.no_pesel ? form.pesel : nil,
            # birth_date: form.birth_date,
            # street_name: form.street_name,
            # building_no: form.building_no,
            # apartment_no: form.apartment_no,
            # postal_code: normalize_zip_code(form.postal_code),
            # city: form.city,
            # passport_number: form.passport_number,
            # residence_card_number: form.residence_card_number,
            # certificates: form.certificates
          }

          if needs_guardian_consent?
            attributes.merge!({
                                guardian_consent_email: form.guardian_consent_email,
                                guardian_consent_confirmation_token: generate_guardian_token,
                                guardian_consent_confirmation_sent: Time.current
                              })
          end

          attributes
        end

        def consents
          return { rodo: @form.rodo, presidential_agreement: @form.presidential_agreement } if form.is_adult?

          {
            rodo_non_adult: @form.rodo_non_adult,
            rodo_2_non_adult: @form.rodo_2_non_adult,
            presidential_agreement_non_adult: @form.presidential_agreement_non_adult,
          }
        end

        def needs_guardian_consent?
          form.is_adult == false && form.guardian_consent_email.present?
        end

        def generate_guardian_token
          SecureRandom.urlsafe_base64(32)
        end

        def handle_guardian_consent
          send_guardian_consent_email
        end

        def send_guardian_consent_email
          Decidim::Volunteering::Registration::VolunteerRegistrationGuardianMailer.confirmation_email(
            guardian_email: @user_additional.guardian_consent_email,
            user: @user,
            token: @user_additional.guardian_consent_confirmation_token,
            organization: form.current_organization,
            first_name: form.first_name,
            last_name: form.last_name
          ).deliver_now
        end

        def save_user_identification_photo
          return unless form.identification_photo
          @user.additional_data.identification_photo = build_image_blob(form.identification_photo)
          @user.additional_data.save!
        end

        def build_image_blob(file)
          ActiveStorage::Blob.create_and_upload!(io: file, filename: file.original_filename, content_type: file.content_type)
        end
      end
    end
  end
end
