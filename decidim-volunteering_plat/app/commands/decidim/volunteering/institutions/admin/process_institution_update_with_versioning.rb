# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class ProcessInstitutionUpdateWithVersioning < Decidim::Command
          include ::Decidim::AttachmentAttributesMethods

          def initialize(form, institution)
            @form = form
            @institution = institution
          end

          def call
            return broadcast(:invalid) if form.invalid?

            # Always work with main institution
            main_institution = @institution.main_institution

            transaction do
              # Create or update draft version
              draft = create_or_update_draft(main_institution)

              # Update main institution status to requires_validation after creating draft
              # But preserve 'new' status for organizations that are still in initial state
              status_changed = false
              if draft.persisted? && main_institution.status != Enums::InstitutionStatus::REQUIRES_VALIDATION && main_institution.status != Enums::InstitutionStatus::NEW
                main_institution.update!(status: Enums::InstitutionStatus::REQUIRES_VALIDATION)
                status_changed = true
              end

              # Send notification if status changed to requires_validation
              send_new_institution_notification(main_institution) if status_changed

              if draft.persisted?
                broadcast(:ok, draft)
              else
                broadcast(:invalid)
              end
            end
          rescue ActiveRecord::RecordInvalid => e
            Rails.logger.error "Institution draft creation failed: #{e.message}"
            broadcast(:invalid)
          end

          private

          attr_reader :form, :institution

          def create_or_update_draft(main_institution)
            # Get existing draft or create new one
            draft = main_institution.current_draft || main_institution.create_draft_version

            # Update draft with form data - using specific attributes method
            update_attributes_from_form(draft)

            # Handle logo upload using Decidim's attachment_attributes helper
            logo_attrs = attachment_attributes(:logo)
            if logo_attrs[:logo].present?
              begin
                new_blob = case logo_attrs[:logo]
                           when ActiveStorage::Blob then logo_attrs[:logo]
                           when String then ActiveStorage::Blob.find_signed(logo_attrs[:logo])
                           end
                unless draft.logo.attached? && new_blob && draft.logo.blob == new_blob
                  draft.logo.purge if draft.logo.attached?
                  draft.logo.attach(logo_attrs[:logo])
                  Rails.logger.info "Attached new logo to draft #{draft.id}"
                end
              rescue ActiveRecord::InvalidForeignKey => e
                Rails.logger.warn "Failed to attach logo to draft: #{e.message}. Skipping logo attachment."
              end
            elsif !draft.logo.attached? && main_institution.logo.attached?
              # If no new logo provided but draft doesn't have logo and main institution has logo,
              # copy logo from main institution to draft to prevent logo deletion
              begin
                draft.logo.attach(main_institution.logo.blob)
                Rails.logger.info "Copied logo from main institution to draft #{draft.id}"
              rescue ActiveRecord::InvalidForeignKey => e
                Rails.logger.warn "Failed to copy logo from main institution to draft: #{e.message}."
              end
            end

            draft.save!
            draft
          end

          private

          def update_attributes_from_form(draft)
            # Update basic attributes
            draft.name = form.name if form.name.present?
            draft.short_name = form.short_name
            draft.email = form.email if form.email.present?
            draft.phone_number = form.phone_number if form.phone_number.present?
            draft.website = form.website
            draft.street_name = form.street_name if form.street_name.present?
            draft.building_no = form.building_no if form.building_no.present?
            draft.apartment_no = form.apartment_no if form.apartment_no.present?
            draft.postal_code = form.postal_code if form.postal_code.present?
            draft.city = form.city if form.city.present?
            draft.nip = form.nip if form.nip.present?
            draft.krs = form.krs
            draft.regon = form.regon if form.regon.present?
            draft.legal_form = form.legal_form if form.legal_form.present?
            draft.video = form.video
            draft.is_branch = form.is_branch if form.respond_to?(:is_branch)
            draft.contact_email = form.contact_email if form.contact_email.present?
            draft.contact_phone = form.contact_phone

            # Update JSON fields
            draft.social_media = form.social_media

            # Update translatable attributes
            draft.description = form.description if form.description.present?
            draft.faq_about_us = form.faq_about_us
            draft.faq_mission_values = form.faq_mission_values
            draft.faq_volunteers_role = form.faq_volunteers_role
            draft.faq_what_makes_us_unique = form.faq_what_makes_us_unique
            draft.faq_volunteers_support = form.faq_volunteers_support
            draft.contact_additional_info = form.contact_additional_info
          end

          def institution_attribute_names
            Decidim::Volunteering::Institutions::Institution.attribute_names - ['id', 'created_at', 'updated_at']
          end

          def send_new_institution_notification(institution)
            admins = Decidim::Volunteering::NotificationHelper.users_with_notification(
              institution.organization,
              :admin,
              :email_rejestracja_nowa_o,
              default_value: true
            )

            admins.each do |admin|
              Decidim::Volunteering::Institutions::Admin::InstitutionVerificationMailer
                .send_new_institution_to_admin(admin, institution)
                .deliver_later
            end
          end
        end
      end
    end
  end
end
