# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class InstitutionsController < ApplicationController
          EXPORT_FORMATS = %w(csv xlsx).freeze
          include Decidim::ApplicationHelper
          include Decidim::Volunteering::Institutions::Admin::InstitutionsHelper
          include Decidim::Volunteering::Institutions::Admin::InstitutionVersionsHelper
          include Decidim::Paginable
          include Decidim::Volunteering::Institutions::Admin::Filterable
          include Decidim::Volunteering::Institutions::Admin::StatusBasedActionsProvider
          include Decidim::Volunteering::Institutions::ContactFieldsChangeDetector

          helper VolunteeringPlat::DecidimJsMessagesHelper
          helper Decidim::VolunteeringPlat::TagsHelper
          helper Decidim::Volunteering::Institutions::Admin::InstitutionVersionsHelper

          layout "decidim/admin/institutions/institution", only: [:show, :edit, :update, :coordinators, :new_coordinator_invitation, :send_coordinator_invitation, :version_diff]

          helper_method :status_options, :is_branch_options, :query

          rescue_from ActiveRecord::RecordNotFound, with: :handle_institution_not_found

          def index
            return redirect_to(decidim_admin_volunteering_institutions.institution_path(current_user.institution)) if organizer_limited_to_own_institution?

            enforce_permission_to(:read, :volunteering_institutions)

            @institutions = filtered_collection
          end

          def export
            return redirect_to(decidim_admin_volunteering_institutions.institution_path(current_user.institution)) if organizer_limited_to_own_institution?

            enforce_permission_to(:read, :volunteering_institutions)

            export_format = params[:export_format].to_s.downcase
            unless EXPORT_FORMATS.include?(export_format)
              head :unprocessable_content
              return
            end

            institutions = query.result
            result = InstitutionsExportService.new(institutions:, format: export_format).call
            log_institutions_export(export_format, institutions.size)
            content = export_format == "csv" ? "\uFEFF#{result[:content]}" : result[:content]

            send_data content,
                      filename: result[:filename],
                      type: result[:content_type],
                      disposition: "attachment"
          end

          def search
            enforce_permission_to(:read, :volunteering_institutions)
            institutions = Decidim::Volunteering::Institutions::Institution.active.where(regon: params[:regon], decidim_organization_id: current_organization.id).collect { |institution|
              {
                id: institution.id,
                name: institution.name
              }
            }

            respond_to do |format|
              format.json { render json: institutions }
            end
          end

          def show
            @institution = find_institution_for_display
            @main_institution = @institution.main_institution
            enforce_permission_to(:read, :volunteering_institutions, institution: @main_institution)
          end

          def edit
            @institution = find_institution
            # Allow admin full access, for organization users check if it's their institution
            if current_user.admin?
              enforce_permission_to(:update, :volunteering_institutions, institution: @institution)
            else
              enforce_permission_to(:update, :volunteering_institutions, institution: @institution)
            end

            # Use draft version for editing if it exists
            institution_for_form = @institution.has_draft? ? @institution.current_draft : @institution

            @form = form(Decidim::Volunteering::Institutions::InstitutionForm)
                      .from_model(institution_for_form)
                      .with_context(current_user: current_user, current_organization: current_organization, institution: @institution)

            # Populate social media fields using command
            Decidim::Volunteering::Institutions::Admin::PopulateInstitutionForm.call(@form, institution_for_form)
          end

          def update
            @institution = find_institution
            enforce_permission_to(:update, :volunteering_institutions, institution: @institution)

            # Build the form with processed social media params
            @form = build_institution_form

            # Check if only contact fields have changed OR if admin is editing
            # Admin edits bypass versioning system to avoid approval requirement
            # per requirement: changes made by admin should not trigger verification mechanism
            if only_contact_fields_changed?(@form, @institution)
              # Use direct update for contact-only changes
              Decidim::Volunteering::Institutions::Admin::ProcessInstitutionUpdate.call(@institution, @form, current_user) do
                on(:ok) do |result_type|
                  case result_type
                  when :contact_updated_active
                    flash[:notice] = I18n.t("institutions.update.success_contact_updated_active", scope: "decidim.admin", default: "Dane kontaktowe zostały zaktualizowane. Organizacja pozostaje aktywna.")
                  when :contact_updated_pending
                    flash[:notice] = I18n.t("institutions.update.success_contact_updated_pending", scope: "decidim.admin", default: "Dane kontaktowe zostały zaktualizowane. Organizacja nadal oczekuje na walidację.")
                  when :contact_updated
                    flash[:notice] = I18n.t("institutions.update.success_contact_updated", scope: "decidim.admin", default: "Dane kontaktowe zostały zaktualizowane.")
                  else
                    flash[:notice] = I18n.t("institutions.update.success", scope: "decidim.admin", default: "Organizacja została zaktualizowana pomyślnie.")
                  end

                  redirect_to decidim_admin_volunteering_institutions.institution_path(@institution.main_institution)
                end

                on(:invalid) do
                  Decidim::Volunteering::Institutions::Admin::PopulateInstitutionForm.call(@form, @institution)

                  flash.now[:alert] = I18n.t("institutions.update.error", scope: "decidim.admin")
                  render :edit
                end
              end
            else
              # Use versioning for organizer changes that require admin approval
              Decidim::Volunteering::Institutions::Admin::ProcessInstitutionUpdateWithVersioning.call(@form, @institution) do
                on(:ok) do |draft_institution|
                  flash[:notice] = I18n.t("institutions.update.success_draft_created", scope: "decidim.admin", default: "Zmiany zostały zapisane jako wersja robocza i oczekują na zatwierdzenie.")

                  redirect_to decidim_admin_volunteering_institutions.institution_path(@institution.main_institution)
                end

                on(:invalid) do
                  Decidim::Volunteering::Institutions::Admin::PopulateInstitutionForm.call(@form, @institution)

                  flash.now[:alert] = I18n.t("institutions.update.error", scope: "decidim.admin")
                  render :edit
                end
              end
            end
          end

          def coordinators
            @institution = find_institution
            enforce_permission_to(:read, :volunteering_institutions, institution: @institution)
            @coordinators = @institution.organizers
                                        .joins(:user)
                                        .includes(:user)
                                        .order("decidim_users.name")
            @invitations = @institution.invitations
                                       .includes(:invited_by)
                                       .order(:created_at)
          end

          def new_coordinator_invitation
            @institution = find_institution
            enforce_permission_to(:update, :volunteering_institutions, institution: @institution)
            @form = Decidim::Volunteering::Institutions::Admin::CoordinatorInvitationForm.new.with_context(
              institution: @institution
            )
          end

          def send_coordinator_invitation
            @institution = find_institution
            enforce_permission_to(:update, :volunteering_institutions, institution: @institution)

            @form = Decidim::Volunteering::Institutions::Admin::CoordinatorInvitationForm.from_params(
              params
            ).with_context(
              institution: @institution
            )

            Decidim::Volunteering::Institutions::Admin::SendCoordinatorInvitation.call(
              @form,
              @institution,
              current_user
            ) do
              on(:ok) do
                flash[:notice] = I18n.t("decidim.admin.institutions.coordinator_invitation.success")
                redirect_to coordinators_institution_path(@institution)
              end

              on(:invalid) do
                Rails.logger.error "Form validation failed for coordinator invitation:"
                Rails.logger.error "Form errors: #{@form.errors.full_messages}"
                flash.now[:alert] = I18n.t("decidim.admin.institutions.coordinator_invitation.error")
                render "new_coordinator_invitation"
              end
            end
          end

          def resend_invitation
            @institution = find_institution
            enforce_permission_to(:update, :volunteering_institutions, institution: @institution)

            @invitation = @institution.invitations.find(params[:invitation_id])

            Decidim::Volunteering::Institutions::Admin::ResendCoordinatorInvitation.call(@institution, @invitation, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("decidim.admin.institutions.coordinator_invitation.resent")
                redirect_to coordinators_institution_path(@institution)
              end

              on(:invalid) do
                flash[:alert] = I18n.t("decidim.admin.institutions.coordinator_invitation.cannot_resend")
                redirect_to coordinators_institution_path(@institution)
              end
            end
          end

          def approve
            @institution = find_institution
            main_institution = @institution.main_institution
            enforce_permission_to(:update, :volunteering_institutions, institution: main_institution)

            Decidim::Volunteering::Institutions::Admin::ApproveInstitution.call(
              main_institution,
              current_user
            ) do
              on(:ok) do
                flash[:notice] = I18n.t("institutions.approve.success", scope: "decidim.admin")
                redirect_to decidim_admin_volunteering_institutions.institutions_path
              end

              on(:invalid) do |errors|
                if errors.any?
                  flash[:alert] = errors.full_messages.first
                  redirect_to decidim_admin_volunteering_institutions.institution_path(main_institution)
                else
                  flash[:alert] = I18n.t("institutions.actions.unauthorized", scope: "decidim.admin")
                  redirect_to decidim_admin_volunteering_institutions.institutions_path
                end
              end
            end
          end

          def reject
            @institution = find_institution
            main_institution = @institution.main_institution
            enforce_permission_to(:update, :volunteering_institutions, institution: main_institution)

            comment = params[:comment].to_s.strip

            Decidim::Volunteering::Institutions::Admin::RejectInstitution.call(
              main_institution,
              current_user,
              comment
            ) do
              on(:ok) do
                flash[:notice] = I18n.t("institutions.suspend.success", scope: "decidim.admin")
                redirect_to decidim_admin_volunteering_institutions.institution_path(main_institution)
              end

              on(:invalid) do
                flash[:alert] = I18n.t("institutions.actions.unauthorized", scope: "decidim.admin")
                redirect_to decidim_admin_volunteering_institutions.institution_path(main_institution)
              end

              on(:invalid_comment) do
                flash[:alert] = I18n.t("institutions.suspend.error_no_comment", scope: "decidim.admin")
                redirect_to decidim_admin_volunteering_institutions.institution_path(main_institution)
              end
            end
          end

          def request_changes
            @institution = find_institution
            main_institution = @institution.main_institution
            enforce_permission_to(:update, :volunteering_institutions, institution: main_institution)

            comment = params[:comment].to_s.strip

            Decidim::Volunteering::Institutions::Admin::RequestInstitutionChanges.call(
              main_institution,
              current_user,
              comment
            ) do
              on(:ok) do
                flash[:notice] = I18n.t("institutions.request_changes.success", scope: "decidim.admin")
                redirect_to decidim_admin_volunteering_institutions.institution_path(main_institution)
              end

              on(:invalid) do
                flash[:alert] = I18n.t("institutions.actions.unauthorized", scope: "decidim.admin")
                redirect_to decidim_admin_volunteering_institutions.institution_path(@institution)
              end

              on(:invalid_comment) do
                flash[:alert] = I18n.t("institutions.request_changes.error_no_comment", scope: "decidim.admin")
                redirect_to decidim_admin_volunteering_institutions.institution_path(@institution)
              end
            end
          end

          def reset_countdown
            @institution = find_institution
            enforce_permission_to(:update, :volunteering_institutions, institution: @institution)

            Decidim::Volunteering::Institutions::Admin::ResetInstitutionCountdown.call(
              @institution,
              current_user
            ) do
              on(:ok) do
                flash[:notice] = I18n.t("institutions.reset_countdown.success", scope: "decidim.admin")
                redirect_to decidim_admin_volunteering_institutions.institutions_path
              end

              on(:invalid) do
                flash[:alert] = I18n.t("institutions.actions.unauthorized", scope: "decidim.admin")
                redirect_to decidim_admin_volunteering_institutions.institutions_path
              end
            end
          end

          def remove_coordinator
            @institution = find_institution
            inst = @institution
            enforce_permission_to(:remove_coordinator, :volunteering_institutions, institution: @institution)

            Decidim::Volunteering::Institutions::Admin::FindUserForRemoval.call(params[:user_id]) do
              on(:ok) do |result|
                user = result[:user]

                Decidim::Volunteering::Institutions::Admin::RemoveCoordinator.call(inst, user, current_user) do
                  on(:ok) do
                    flash[:notice] = I18n.t("decidim.admin.institutions.remove_coordinator.success", user_name: user.name)
                    redirect_to decidim_admin_volunteering_institutions.institutions_path
                  end

                  on(:ok_with_institution_deletion) do
                    flash[:notice] = I18n.t("decidim.admin.institutions.remove_coordinator.success_with_deletion", user_name: user.name)
                    redirect_to decidim_admin_volunteering_institutions.institutions_path
                  end

                  on(:invalid) do
                    flash[:alert] = I18n.t("decidim.admin.institutions.remove_coordinator.error")
                    redirect_to decidim_admin_volunteering_institutions.institutions_path
                  end
                end
              end

              on(:user_not_found) do
                flash[:alert] = I18n.t("decidim.admin.institutions.remove_coordinator.user_not_found")
                redirect_to decidim_admin_volunteering_institutions.institutions_path
              end
            end
          end

          def destroy
            @institution = find_institution
            enforce_permission_to(:delete, :volunteering_institutions, institution: @institution)

            Decidim::Volunteering::Institutions::Admin::DeleteInstitution.call(@institution, current_user, force: true) do
              on(:ok) do
                flash[:notice] = I18n.t("institutions.delete.success", scope: "decidim.admin")
                redirect_to decidim_admin_volunteering_institutions.institutions_path
              end

              on(:invalid) do |reason|
                case reason
                when :cannot_be_deleted
                  flash[:alert] = I18n.t("institutions.delete.cannot_be_deleted", scope: "decidim.admin")
                when :no_institution
                  flash[:alert] = I18n.t("institutions.delete.not_found", scope: "decidim.admin")
                else
                  flash[:alert] = I18n.t("institutions.delete.error", scope: "decidim.admin")
                end
                # Redirect to institutions list instead of individual institution page
                # because the institution might be already deleted/anonymized
                redirect_to decidim_admin_volunteering_institutions.institutions_path
              end
            end
          end

          def version_diff
            @institution = find_institution
            main_institution = @institution.main_institution
            enforce_permission_to(:read, :volunteering_institutions, institution: main_institution)

            # Check if user can view changes (admin or organizer of this institution)
            can_view_changes = current_user.admin? ||
                               (current_user.roles.include?("vplat_organizer") && current_user.institution == main_institution)

            unless can_view_changes && main_institution.has_draft?
              flash[:alert] = I18n.t("institutions.version_diff.access_denied", scope: "decidim.admin", default: "Brak dostępu do porównywania wersji")
              redirect_to decidim_admin_volunteering_institutions.institution_path(main_institution) and return
            end

            # Compare draft with main institution
            draft_version = main_institution.current_draft

            if draft_version
              @version_diff = institution_version_diff(draft_version, main_institution)
              @previous_version = main_institution
              @institution = draft_version # Show draft as current
            else
              @version_diff = {}
              @previous_version = nil
            end

            render :version_diff
          end

          private

          def log_institutions_export(export_format, records_count)
            Decidim::ActionLogger.log(
              "export_institutions",
              current_user,
              current_organization,
              nil,
              {
                visibility: "admin-only",
                export_format:,
                filters: export_filters,
                records_count:
              }
            )
          end

          def export_filters
            ransack_params.slice(*filters, :s)
          end

          # Coordinators manage one organization and must not download or browse the full list.
          def organizer_limited_to_own_institution?
            current_user.roles.include?("vplat_organizer") && current_user.institution.present? && !current_user.admin?
          end

          def build_institution_form
            # Process social media fields
            processed_params = process_social_media_params(params[:institution]&.dup || {})

            form(Decidim::Volunteering::Institutions::InstitutionForm)
              .from_params(processed_params)
              .with_context(
                current_user: current_user,
                current_organization: current_organization,
                institution: @institution
              )
          end

          def process_social_media_params(inst_params)
            if inst_params[:social_media_labels] && inst_params[:social_media_urls]
              labels = inst_params.delete(:social_media_labels)
              urls = inst_params.delete(:social_media_urls)

              inst_params[:social_media] = Decidim::Volunteering::Institutions::Admin::SocialMediaConverter.form_arrays_to_hash(labels, urls)
            else
              inst_params[:social_media] = {}
            end

            inst_params
          end

          def find_institution
            @find_institution ||= Decidim::Volunteering::Institutions::Institution.active.includes(:organization).find(params[:id])
          end

          def find_baseline_version_for_comparison
            # Get all versions ordered by creation date (newest first)
            versions = @institution.versions.reorder(created_at: :desc)

            # If there's no versions, return nil
            return nil if versions.empty?

            # Use the most recent version as baseline
            # This represents the state before current unsaved changes
            versions.first
          end

          def find_institution_for_display
            institution = find_institution

            # If this is a draft, get its main institution
            if institution.draft?
              institution = institution.parent || institution
            end

            # For admins and organizers, show draft version if exists
            if institution.has_draft?
              institution.current_draft
            else
              institution
            end
          end

          def handle_institution_not_found
            flash[:alert] = I18n.t("institutions.delete.not_found", scope: "decidim.admin", default: "Organization not found or has been deleted")
            redirect_to decidim_admin_volunteering_institutions.institutions_path
          end
        end
      end
    end
  end
end
