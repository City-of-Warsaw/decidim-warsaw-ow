# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module UpdateAccount
        extend ActiveSupport::Concern

        include ::Decidim::AttachmentAttributesMethods
        include Decidim::VolunteeringPlat::DataFormattingHelper

        included do
          def call
            @form.name = current_user.name
            @form.nickname = current_user.nickname
            return broadcast(:invalid, @form.password) unless @form.valid?

            update_user_additional_data
            update_user_languages
            update_personal_data
            update_avatar
            update_password

            if current_user.valid?
              changes = current_user.changed
              # Save original locale before save (in case it changes)
              original_locale = current_user.locale
              current_user.save!
              notify_followers
              # Override: use our custom email notification logic instead of Decidim's default
              send_custom_update_notification!(changes, original_locale)
              broadcast(:ok, current_user.unconfirmed_email.present?)
            else
              [:avatar, :password].each do |key|
                @form.errors.add key, current_user.errors[key] if current_user.errors.has_key? key
              end
              broadcast(:invalid, @form.password)
            end
          end

          def given_consents
            current_user_given_consents = current_user.additional_data.given_consents.presence || {}
            if current_user.volunteer?
              return current_user_given_consents.merge({ rodo_profile_adult: Time.zone.now.to_i }) if current_user.additional_data.is_adult? && current_user.additional_data.registered_as_adult?

              return current_user_given_consents.merge({ rodo_profile_non_adult: Time.zone.now.to_i })
            end

            current_user_given_consents
          end

          def update_user_additional_data
            Rails.logger.debug "UpdateAccount: id_type = #{@form.id_type.inspect}"
            Rails.logger.debug "UpdateAccount: pesel = #{@form.pesel.inspect}"
            Rails.logger.debug "UpdateAccount: passport_number = #{@form.passport_number.inspect}"
            Rails.logger.debug "UpdateAccount: residence_card_number = #{@form.residence_card_number.inspect}"
            
            # Determine which ID fields should be cleared based on id_type selection
            id_fields = case @form.id_type
                       when 'pesel'
                         {
                           pesel: @form.pesel,
                           passport_number: nil,
                           residence_card_number: nil
                         }
                       when 'passport'
                         {
                           pesel: nil,
                           passport_number: @form.passport_number,
                           residence_card_number: nil
                         }
                       when 'residence_card'
                         {
                           pesel: nil,
                           passport_number: nil,
                           residence_card_number: @form.residence_card_number
                         }
                       else
                         {
                           pesel: @form.pesel,
                           passport_number: @form.passport_number,
                           residence_card_number: @form.residence_card_number
                         }
                       end

            attributes = {
              first_name: @form.first_name,
              last_name: @form.last_name,
              birth_date: @form.birth_date,
              phone_number: normalize_phone_number(@form.phone_number),
              street_name: @form.street_name,
              building_no: @form.building_no,
              apartment_no: @form.apartment_no,
              postal_code: normalize_zip_code(@form.postal_code),
              certificates: @form.certificates,
              city: @form.city,
              messaging_email_notifications_enabled: @form.messaging_email_notifications_enabled,
              given_consents:
            }.merge(id_fields)
            
            # Handle partner organization for partners
            if current_user.partner? && @form.partner_organization_name.present?
              partner_org = find_or_create_partner_organization(@form.partner_organization_name)
              attributes[:decidim_volunteering_partner_organization_id] = partner_org.id
            end

            if current_user.additional_data.nil?
              additional_data = Decidim::Volunteering::Accounts::UserAdditionalData.new(user: @form.current_user, organization: @form.current_organization)
              additional_data.save!
              current_user.additional_data = additional_data
            end
            current_user.additional_data.assign_attributes(attributes)
            current_user.additional_data.save! if current_user.additional_data.valid?
          end
          
          def find_or_create_partner_organization(name)
            organization_name = name.strip
            
            Decidim::Volunteering::PartnerOrganization.find_or_create_by!(
              name: organization_name,
              decidim_organization_id: @form.current_organization.id
            )
          end

          def update_user_languages
            return unless defined?(@form.languages)

            current_user.additional_data.user_additional_data_languages.destroy_all

            @form.languages.each do |language_form|
              if language_form.deleted
                existing_language = current_user.additional_data.user_additional_data_languages
                                                  .find_by(decidim_volunteering_language_id: language_form.language)
                existing_language&.destroy
              elsif language_form.language.present? && language_form.language_proficiency_level.present?
                existing_language = current_user.additional_data.user_additional_data_languages
                                                  .find_by(decidim_volunteering_language_id: language_form.language)
                
                if existing_language
                  existing_language.update!(
                    decidim_volunteering_language_proficiency_level_id: language_form.language_proficiency_level
                  )
                else
                  Decidim::Volunteering::Accounts::UserAdditionalDataLanguage.create!(
                    decidim_volunteering_language_id: language_form.language,
                    decidim_volunteering_language_proficiency_level_id: language_form.language_proficiency_level,
                    user_additional_data: current_user.additional_data
                  )
                end
              end
            end
          end

          # Custom notification logic that sends email only when email address changes
          def send_custom_update_notification!(changes, original_locale)
            return if changes.empty?

            # Only send email notification when email is changed
            return unless changes.include?("email")
            
            # Check if email change is confirmed (unconfirmed_email is set after save)
            email_only_change = current_user.unconfirmed_email.present?

            # Send notification about email change in original locale
            I18n.with_locale(original_locale) do
              changed_fields = [I18n.t("activemodel.attributes.user.email")]

              Decidim::UserUpdateMailer.notify(
                current_user,
                changed_fields,
                email_only_change: email_only_change
              ).deliver_later
            end
          end
        end
      end
    end
  end
end
