# frozen_string_literal: true

module Decidim
  module Admin
    module Officializations
      class UpdateAccount < Decidim::Command

        include Decidim::VolunteeringPlat::DataFormattingHelper

        def initialize(form, user, current_user)
          @form = form
          @user = user
          @current_user = current_user
        end

        def call
          return broadcast(:invalid) if @form.invalid?

          update_attributes

          if @user.valid?
            save_user
            update_volunteer_languages if @user.volunteer?
            broadcast(:ok, @user)
          else
            broadcast(:invalid)
          end
        end

        private

        def update_attributes
          @user.assign_attributes(base_attributes)
          @user.additional_data = create_user_additional_data if @user.additional_data.nil?
          @user.additional_data.assign_attributes(additional_data_attributes) if @user.additional_data.present?
        end

        def save_user
          transaction do
            @user.skip_reconfirmation!
            @user.save!
            @user.additional_data.save!
            log_admin_action
          end
        end

        def create_user_additional_data
          Decidim::Volunteering::Accounts::UserAdditionalData.create!(user: @user, organization: @form.current_organization)
        end

        def base_attributes
          attributes = {
            email: @form.email
          }
          attributes.merge!(password: @form.password) if @form.password.present?
          attributes
        end

        def additional_data_attributes
          attributes = {
            first_name: @form.first_name,
            last_name: @form.last_name
          }

          attributes.merge!(volunteer_attributes) if @user.volunteer?
          attributes.merge!(organizer_attributes) if @user.organizer?
          attributes.merge!(partner_attributes) if @user.partner?

          attributes
        end

        def organizer_attributes
          {
            phone_number: normalize_phone_number(@form.phone_number),
          }
        end

        def partner_attributes
          {
            decidim_volunteering_partner_organization_id: @form.partner_organization,
          }
        end

        def update_volunteer_languages
          @user.additional_data.user_additional_data_languages = @form.languages.reject(&:deleted).map do |language|
            Decidim::Volunteering::Accounts::UserAdditionalDataLanguage.new(
              decidim_volunteering_language_id: language.language,
              decidim_volunteering_language_proficiency_level_id: language.language_proficiency_level,
              user_additional_data: @user.additional_data
            )
          end
          @user.additional_data.save!
        end

        def volunteer_attributes
          {
            first_name: @form.first_name,
            last_name: @form.last_name,
            birth_date: @form.birth_date,
            street_name: @form.street_name,
            building_no: @form.building_no,
            apartment_no: @form.apartment_no,
            postal_code: normalize_zip_code(@form.postal_code),
            city: @form.city,
            pesel: @form.pesel,
            passport_number: @form.passport_number,
            residence_card_number: @form.residence_card_number,
            certificates: @form.certificates,
            guardian_consent_email: @form.guardian_consent_email
          }
        end

        def log_admin_action
          Decidim.traceability.perform_action!(
            "update",
            @user,
            @current_user,
            {
              resource_title: "#{@user.additional_data.first_name} #{@user.additional_data.last_name}".strip,
              resource_url: "",
              email: @user.email,
              user_id: @user.id
            }
          )
        end
      end
    end
  end
end
