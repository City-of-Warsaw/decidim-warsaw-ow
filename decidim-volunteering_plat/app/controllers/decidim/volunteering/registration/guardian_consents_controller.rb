# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class GuardianConsentsController < Decidim::ApplicationController
        layout "layouts/decidim/application"

        before_action :skip_store_location_for_guardian_consent

        def show
          @token = params[:token]

          if @token.blank?
            flash[:alert] = I18n.t("decidim.volunteering.registration.guardian_consents.invalid_token")
            return redirect_to decidim.root_path
          end

          @user_additional_data = find_user_by_token(@token)

          if @user_additional_data.nil?
            flash[:alert] = I18n.t("decidim.volunteering.registration.guardian_consents.invalid_token")
            return redirect_to decidim.root_path
          end

          if @user_additional_data.guardian_consent_confirmed?
            flash[:notice] = I18n.t("decidim.volunteering.registration.guardian_consents.already_confirmed")
            return redirect_to decidim.root_path
          end

          if consent_expired?
            flash[:alert] = I18n.t("decidim.volunteering.registration.guardian_consents.expired")
            return redirect_to decidim.root_path
          end

          # Automatically confirm the guardian consent
          confirm_guardian_consent
        end

        private

        def find_user_by_token(token)
          Decidim::Volunteering::Accounts::UserAdditionalData.find_by(
            guardian_consent_confirmation_token: token
          )
        end

        def consent_expired?
          return false unless @user_additional_data.guardian_consent_confirmation_sent

          @user_additional_data.guardian_consent_confirmation_sent < 24.hours.ago
        end

        def confirm_guardian_consent
          @user_additional_data.update!(
            guardian_consent_confirmation_date: Time.current,
            guardian_consent_confirmation_token: nil
          )

          # Send confirmation email to the volunteer
          send_confirmation_email_to_volunteer

          flash[:notice] = I18n.t("decidim.volunteering.registration.guardian_consents.confirmed_successfully")
          redirect_to decidim.root_path
        end

        def send_confirmation_email_to_volunteer
          Decidim::Volunteering::Registration::VolunteerRegistrationGuardianMailer
            .guardian_consent_confirmed_email(
              user: @user_additional_data.user,
              organization: current_organization
            ).deliver_now
        end

        def skip_store_location_for_guardian_consent
          store_location_for(:user, nil)
          session.delete(:user_return_to)
        end
      end
    end
  end
end
