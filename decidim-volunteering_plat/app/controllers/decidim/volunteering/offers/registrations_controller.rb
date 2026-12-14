# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class RegistrationsController < ApplicationController
        include Decidim::Forms::Concerns::HasQuestionnaire
        include Decidim::VolunteeringPlat::TagsHelper

        attr_reader :offer

        helper_method :offer, :scope, :blank_language, :id_for_language, :applied_to_offer?

        before_action :check_user_data_completeness, only: [:create, :new]
        before_action :check_volunteer_age, only: [:create, :new]

        def new
          enforce_permission_to(:enter_registration, :offer, offer:)

          raise ActionController::RoutingError, "Not Found" unless offer.registration_method_decidim_form?

          return redirect_to offer_path(offer) if offer.applied_by?(current_user)

          if offer.individual_offer?
            @form = form(OfferIndividualRegistrationForm).instance
            @form.populate(current_user, offer)
            render :new_individual
          else
            @form = form(OfferGroupRegistrationForm).instance
            @form.populate(current_user, offer)
            render :new_group
          end
        end

        def create
          enforce_permission_to(:register, :offer, offer:)
          if offer.individual_offer?
            create_individual_application
          else
            create_group_application
          end
        end

        def scope
          "decidim.volunteering.offers.registration_form"
        end

        def blank_language
          @blank_language ||= Decidim::Volunteering::Offers::LanguageForm.new
        end

        def id_for_language(language)
          "language_#{language.to_param}"
        end

        private

        def check_user_data_completeness
          return unless offer.individual_offer?

          user_data = current_user&.additional_data
          return if user_data&.user_personal_data_complete?

          session[:return_to_after_profile_update] = request.fullpath
          redirect_to decidim.account_path, alert: t("registration.address_data_required", scope:)
        end

        # The join button checks the age only after the profile is complete. Completing the profile during
        # registration returns straight to this URL, so the same check has to run here (WUM-2872).
        def check_volunteer_age
          return unless offer.individual_offer?
          return if performed?

          user_data = current_user&.additional_data
          return unless user_data&.user_personal_data_complete?

          age = user_data.age
          return if age.present? && age >= offer.volunteer_age.to_i

          redirect_to offer_path(offer), alert: minimum_age_message
        end

        def minimum_age_message
          message_scope = "decidim.volunteering.offers.registration_modal.minimum_age"
          "#{I18n.t("title", scope: message_scope)} #{I18n.t("message_row_1", scope: message_scope, age: offer.volunteer_age)}"
        end

        def offer
          @offer ||= Decidim::Volunteering::Offer.find(params[:offer_id])
        end

        def applied_to_offer?
          offer.offer_application.find(decidim_user_id: current_user)
        end

        def create_individual_application
          @form = form(OfferIndividualRegistrationForm).from_params(params.merge({ application_type: :individual, application_status: :awaiting }), session_token:)
          @form.questionnaire.tos_agreement = @form.consent_accepted? if @form.questionnaire.present?
          save_form(@form, :new_individual)
        end

        def create_group_application
          @form = form(OfferGroupRegistrationForm).from_params(params).with_context({ offer: , current_user:, session_token: })
          @form.questionnaire.tos_agreement = @form.consent_accepted? if @form.questionnaire.present?
          save_form(@form, :new_group)
        end

        def questionnaire_for
          offer
        end

        def save_form(offer_form, template)
          CreateOfferApplication.call(offer_form, offer) do
            on(:ok) do
              redirect_to offer_registration_confirmation_path(offer)
            end

            on(:invalid) do
              offer_form.restore_identity_from_profile if offer_form.respond_to?(:restore_identity_from_profile)
              flash.now[:alert] = I18n.t("registration.error", scope:)
              render template
            end
          end
        end
      end
    end
  end
end
