# frozen_string_literal: true

module Decidim
  module Volunteering
    module Migration
      class CompleteOrganizerMigration < Decidim::Command
        include Decidim::VolunteeringPlat::DataFormattingHelper

        def initialize(form, user)
          @form = form
          @user = user
        end

        def call
          return broadcast(:invalid) if form.invalid?

          # For migrated organizers without additional_data, we need to create it
          # For those with additional_data, it should be marked as migrated
          if user.volunteering_user_additional_data.present?
            return broadcast(:invalid) unless user.volunteering_user_additional_data.migrated?
          end

          # Check if institution with same REGON exists
          if form.institution.regon.present?
            existing_institution = Decidim::Volunteering::Institutions::Institution.find_by(regon: form.institution.regon)
            return broadcast(:institution_exists) if existing_institution.present?
          end

          transaction do
            create_or_update_institution
            update_user_tos_acceptance
            create_or_update_user_additional_data_with_institution
            ## set institution status to new
            @institution.update!(status: :new)
            subscribe_to_bulletin_list
            send_new_institution_notification
            update_institution_logo_image
          end
          broadcast(:ok)
        rescue ActiveRecord::RecordInvalid => e
          Rails.logger.error "[CompleteOrganizerMigration] Migration failed for user #{user.id}: #{e.message}"
          Rails.logger.error "[CompleteOrganizerMigration] Record errors: #{e.record.errors.full_messages.join(', ')}" if e.record

          transfer_validation_errors_to_form(e.record) if e.record
          broadcast(:invalid)
        end

        private

        attr_reader :form, :user

        def create_or_update_institution
          @institution = Decidim::Volunteering::Institutions::Institution.create!(
            institution_attributes.merge(social_media_attributes).merge(status: :new)
          )
        end

        def consents
          {
            rodo: @form.rodo,
            presidential_agreement: @form.presidential_agreement,
          }
        end

        def update_user_tos_acceptance
          user.update!(
            accepted_tos_version: user.organization.tos_version,
            newsletter_notifications_at: nil # Newsletter subscription now handled by Bulletin module via rodo checkbox
          )
        end

        def create_or_update_user_additional_data_with_institution
          if user.volunteering_user_additional_data.present?
            # Update existing additional data with new form values
            user.volunteering_user_additional_data.update!(
              first_name: form.first_name,
              last_name: form.last_name,
              phone_number: form.organizer_phone_number,
              given_consents:,
              volunteering_institution_id: @institution.id,
              migrated: false
            )
          else
            # Create new additional data from migration form
            Decidim::Volunteering::Accounts::UserAdditionalData.create!(
              first_name: form.first_name,
              last_name: form.last_name,
              phone_number: form.organizer_phone_number,
              decidim_user_id: user.id,
              decidim_organization_id: user.organization.id,
              volunteering_institution_id: @institution.id,
              given_consents:,
              migrated: false,
              created_at: Time.current,
              updated_at: Time.current
            )
          end
        end

        def institution_attributes
          institution_form = form.institution
          {
            name: institution_form.name,
            short_name: institution_form.short_name.presence || institution_form.name,
            street_name: institution_form.street_name,
            building_no: institution_form.building_no,
            apartment_no: institution_form.apartment_no,
            postal_code: normalize_zip_code(institution_form.postal_code),
            city: institution_form.city,
            nip: institution_form.nip,
            krs: institution_form.krs,
            regon: institution_form.regon,
            website: institution_form.website,
            email: institution_form.email,
            phone_number: institution_form.phone_number,
            legal_form: institution_form.legal_form,
            description: institution_form.description,
            logo: institution_form.logo,
            video: institution_form.video,
            contact_email: institution_form.contact_email,
            contact_phone: institution_form.contact_phone,
            contact_additional_info: institution_form.contact_additional_info,
            faq_about_us: institution_form.faq_about_us,
            faq_mission_values: institution_form.faq_mission_values,
            faq_volunteers_role: institution_form.faq_volunteers_role,
            faq_what_makes_us_unique: institution_form.faq_what_makes_us_unique,
            faq_volunteers_support: institution_form.faq_volunteers_support,
            is_branch: institution_form.is_branch,
            organization: user.organization
          }
        end

        def given_consents
          (consents || {}).transform_values { |value| value == true ? Time.zone.now.to_i : nil }
        end

        def social_media_attributes
          social_media_data = {}

          if form.social_media_labels.present? && form.social_media_urls.present?
            form.social_media_labels.each_with_index do |label, index|
              next if label.blank? || form.social_media_urls[index].blank?

              social_media_data[label] = form.social_media_urls[index]
            end
          end

          { social_media: social_media_data }
        end

        def subscribe_to_bulletin_list
          return unless form.respond_to?(:rodo) && form.rodo

          list_name = "Lista Koordynatorów Organizacji"
          list = Decidim::Bulletin::List.find_by(
            name: list_name,
            organization: user.organization
          )

          if list
            Decidim::Bulletin::BulletinListSubscriptionService.new.subscribe_user_to_list(user, list)
            Rails.logger.info "User #{user.id} subscribed to bulletin list '#{list_name}' during organizer migration"
          else
            Rails.logger.warn "Bulletin list '#{list_name}' not found for organization #{user.organization.id}"
          end
        rescue => e
          Rails.logger.error "Failed to subscribe user to bulletin list during organizer migration: #{e.message}"
        end

        def send_new_institution_notification
          admins = Decidim::Volunteering::NotificationHelper.users_with_notification(
            @institution.organization,
            :admin,
            :email_rejestracja_nowa_o,
            default_value: true
          )

          admins.each do |admin|
            Decidim::Volunteering::Institutions::Admin::InstitutionVerificationMailer
              .send_new_institution_to_admin(admin, @institution)
              .deliver_later
          end
        end

        def build_image_blob(file)
          ActiveStorage::Blob.create_and_upload!(io: file, filename: file.original_filename, content_type: file.content_type)
        end

        def update_institution_logo_image
          return unless @form.institution.logo

          @institution.logo = build_image_blob(@form.institution.logo)
          @institution.save!
        end

        # Transfer validation errors from ActiveRecord model to the form
        def transfer_validation_errors_to_form(invalid_record)
          case invalid_record
          when Decidim::Volunteering::Institutions::Institution
            # Transfer institution errors to the institution form
            invalid_record.errors.each do |error|
              form.institution.errors.add(error.attribute, error.message)
            end
          when Decidim::User
            # Transfer user errors to the main form
            invalid_record.errors.each do |error|
              form.errors.add(error.attribute, error.message)
            end
          else
            Rails.logger.error "Unhandled record type for error transfer: #{invalid_record.class}"
          end
        end
      end
    end
  end
end
