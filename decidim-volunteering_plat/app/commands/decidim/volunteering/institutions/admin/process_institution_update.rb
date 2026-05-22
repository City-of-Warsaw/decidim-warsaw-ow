# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        # Processes direct updates to institutions without versioning
        #
        # This command is used when:
        # - Only contact fields are being updated
        # - An administrator is making changes (admin edits bypass verification)
        #
        # When admin edits, verification mechanism is NOT triggered to avoid
        # requiring admin to approve their own changes. This does not affect
        # cyclic verification which runs automatically on a schedule.
        class ProcessInstitutionUpdate < Decidim::Command
          include Decidim::Volunteering::Institutions::ContactFieldsChangeDetector
          include Decidim::VolunteeringPlat::DataFormattingHelper
          include ::Decidim::AttachmentAttributesMethods

          def initialize(institution, form, current_user)
            @institution = institution
            @form = form
            @current_user = current_user
          end

          def call
            return broadcast(:invalid) unless form.valid?

            @contact_only_update = only_contact_fields_changed?(form, institution)

            transaction do
              update_institution!
              update_status_if_needed!
            end

            if @contact_only_update
              case institution.status
              when Enums::InstitutionStatus::CONFIRMED
                broadcast(:ok, :contact_updated_active)
              when Enums::InstitutionStatus::REQUIRES_VALIDATION, Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION, Enums::InstitutionStatus::NEW
                broadcast(:ok, :contact_updated_pending)
              else
                broadcast(:ok, :contact_updated)
              end
            elsif status_changed_to_validation?
              broadcast(:ok, :validation_required)
            else
              broadcast(:ok, :success)
            end
          end

          private

          attr_reader :institution, :form, :current_user

          def update_institution!
            Decidim.traceability.perform_action!(
              :update,
              institution,
              current_user
            ) do
              Decidim::Volunteering::Institutions::Admin::UpdateInstitution.call(form, institution)

              # If this is contact-only update on main institution and there's a draft version, update it too
              if @contact_only_update && institution.main_institution? && institution.has_draft?
                update_draft_contact_info(institution.current_draft)
              end

              # If admin updated logo and there's a draft, sync logo to draft as well
              logo_attrs = attachment_attributes(:logo)
              if logo_attrs[:logo].present? && institution.main_institution? && institution.has_draft?
                sync_logo_to_draft(institution.current_draft, logo_attrs[:logo])
              end
            end
          end

          def update_status_if_needed!
            # Skip status change if only contact fields were updated
            return if @contact_only_update

            # Skip status change if current user is admin (admin edits should not require re-verification)
            return if current_user.admin?

            # Skip if already in validation status
            return if institution.status_requires_validation?

            # If institution has status 'new' and current user is an organizer,
            # keep the status as 'new' to allow post-registration corrections
            return if institution.status_new?

            # Don't change status for rejected or deleted institutions
            return if institution.status_rejected? || institution.status_deleted?

            # For all other cases: set status to requires_validation
            @status_changed = true
            institution.update!(status: Enums::InstitutionStatus::REQUIRES_VALIDATION)
            send_new_institution_notification
          end

          def status_changed_to_validation?
            @status_changed
          end

          def send_new_institution_notification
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

          # Update contact information in draft version when contact-only update occurs
          def update_draft_contact_info(draft)
            return unless draft

            contact_attributes = {
              contact_email: form.contact_email,
              contact_phone: normalize_phone_number(form.contact_phone),
              contact_additional_info: form.contact_additional_info
            }

            Decidim.traceability.update!(
              draft,
              current_user,
              contact_attributes,
              visibility: "private-only"
            )

            Rails.logger.info "Updated contact info in draft version #{draft.id} for institution #{institution.id}"
          end

          # Sync logo from main institution to draft when admin updates logo
          def sync_logo_to_draft(draft, logo_blob)
            return unless draft

            begin
              draft.logo.purge if draft.logo.attached?
              draft.logo.attach(logo_blob)
              draft.save!
              Rails.logger.info "Synced logo to draft version #{draft.id} for institution #{institution.id}"
            rescue StandardError => e
              Rails.logger.warn "Failed to sync logo to draft: #{e.message}"
            end
          end
        end
      end
    end
  end
end
