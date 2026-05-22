# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class CreateOrganizerUser < Decidim::Command

        include Decidim::VolunteeringPlat::DataFormattingHelper

        include UserCreator

        def initialize(form)
          @form = form
          @institution_form = form.institution
          form.name = form.first_name
        end

        def call
          if form.invalid?
            Rails.logger.warn("[CreateOrganizerUser] Form validation failed for email #{form.email || 'unknown'}")
            Rails.logger.warn("[CreateOrganizerUser] Main form errors: #{form.errors.full_messages.join(', ')}")

            if form.institution&.invalid?
              Rails.logger.warn("[CreateOrganizerUser] Institution form errors: #{form.institution.errors.full_messages.join(', ')}")
            end

            user = User.has_pending_invitations?(form.current_organization.id, form.email)
            user.invite!(user.invited_by) if user
            return broadcast(:invalid)
          end

          transaction do
            create_institution
            create_user
            create_user_additional_data
            subscribe_to_bulletin_list
            send_new_institution_notification
          end

          broadcast(:ok, @user)
        rescue ActiveRecord::RecordInvalid => e
          Rails.logger.error("[CreateOrganizerUser] ActiveRecord validation failed: #{e.message}")
          Rails.logger.error("[CreateOrganizerUser] Record errors: #{e.record.errors.full_messages.join(', ')}") if e.record

          # Transfer validation errors from the invalid record to the form
          transfer_validation_errors_to_form(e.record) if e.record
          broadcast(:invalid)
        rescue => e
          Rails.logger.error("[CreateOrganizerUser] Unexpected error: #{e.message}")
          Rails.logger.error("[CreateOrganizerUser] Backtrace: #{e.backtrace.first(10).join("\n")}")
          raise e
        end

        def create_user_additional_data
          base_attributes = {
            first_name: form.first_name,
            last_name: form.last_name,
            phone_number: normalize_phone_number(form.organizer_phone_number),
            given_consents:,
            user: @user,
            institution: @institution,
            organization: form.current_organization,
          }
          Decidim::Volunteering::Accounts::UserAdditionalData.create!(base_attributes)
        end

        private

        def institution_attributes
          {
            name: @institution_form.name,
            short_name: @institution_form.short_name,
            nip: @institution_form.nip,
            krs: @institution_form.krs,
            regon: @institution_form.regon,
            is_branch: @institution_form.is_branch,
            legal_form: @institution_form.legal_form,
            video: @institution_form.video,
            social_media: build_social_media_hash,
            contact_email: @institution_form.contact_email,
            contact_phone: @institution_form.contact_phone,
            contact_additional_info: @institution_form.contact_additional_info,
            description: @institution_form.description,
            street_name: @institution_form.street_name,
            building_no: @institution_form.building_no,
            apartment_no: @institution_form.apartment_no,
            postal_code: normalize_zip_code(@institution_form.postal_code),
            city: @institution_form.city,
            email: @institution_form.email,
            phone_number: normalize_phone_number(@institution_form.phone_number),
            website: @institution_form.website,
            organization: @institution_form.current_organization,
            status: Decidim::Volunteering::Institutions::Institution.statuses[:new],
            faq_about_us: @institution_form.faq_about_us,
            faq_mission_values: @institution_form.faq_mission_values,
            faq_volunteers_role: @institution_form.faq_volunteers_role,
            faq_what_makes_us_unique: @institution_form.faq_what_makes_us_unique,
            faq_volunteers_support: @institution_form.faq_volunteers_support,
          }
        end

        def consents
          {
            rodo: @form.rodo,
            presidential_agreement: @form.presidential_agreement,
          }
        end

        def create_institution
          Rails.logger.error "=== CREATING INSTITUTION DEBUG ==="
          Rails.logger.error "Institution attributes: #{institution_attributes.inspect}"

          @institution = Decidim::Volunteering::Institutions::Institution.new(institution_attributes)

          Rails.logger.error "Institution valid?: #{@institution.valid?}"
          unless @institution.valid?
            Rails.logger.error "Institution validation errors: #{@institution.errors.full_messages}"
            Rails.logger.error "Institution errors by field: #{@institution.errors.messages}"
          end

          @institution.save!
          Rails.logger.error "Institution created successfully with ID: #{@institution.id}"
          update_institution_logo_image
        rescue => e
          Rails.logger.error "ERROR creating institution: #{e.message}"
          Rails.logger.error "Backtrace: #{e.backtrace.first(5).join("\n")}"
          raise e
        end

        def update_institution_logo_image
          return unless @institution_form.logo

          @institution.logo = build_image_blob(@institution_form.logo)
          @institution.save!
        end

        def build_social_media_hash
          return {} unless @institution_form.respond_to?(:social_media_labels) && @institution_form.respond_to?(:social_media_urls)

          labels = @institution_form.social_media_labels || []
          urls = @institution_form.social_media_urls || []

          social_media = {}
          labels.each_with_index do |label, index|
            next if label.blank? || urls[index].blank?
            social_media[label] = urls[index]
          end

          social_media
        end

        def build_image_blob(file)
          ActiveStorage::Blob.create_and_upload!(io: file, filename: file.original_filename, content_type: file.content_type)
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
