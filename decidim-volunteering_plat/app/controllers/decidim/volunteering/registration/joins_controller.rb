# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class JoinsController < RegistrationController

        helper Decidim::VolunteeringPlat::TagsHelper

        helper_method :institutions, :invitation

        before_action :require_no_authentication

        def new
          if params[:invitation_token].present?
            @invitation = find_invitation_by_token(params[:invitation_token])
            unless @invitation&.pending?
              flash[:alert] = t("decidim.volunteering.registration.joins.invalid_invitation")
              redirect_to decidim.new_user_session_path and return
            end

            @form = form(NewOrganizerJoinInstitutionForm).from_params(
              {
                sign_up_as: "user",
                email: @invitation.email,
                institution_id: @invitation.institution.id,
                invitation_token: @invitation.invitation_token,
                organizer_phone_number: params[:organizer_phone_number]
              }
            )
          else
            @form = form(NewOrganizerJoinInstitutionForm).from_params(
              { sign_up_as: "user" }
            )
          end
        end

        def create
          if params[:user][:invitation_token].present?
            @invitation = find_invitation_by_token(params[:user][:invitation_token])
            unless @invitation&.pending?
              flash[:alert] = t("decidim.volunteering.registration.joins.invalid_invitation")
              redirect_to decidim.new_user_session_path and return
            end
          end

          @form = form(NewOrganizerJoinInstitutionForm).from_params(params[:user].merge(current_locale:))

          AddNewOrganizerToInstitution.call(@form, @invitation) do
            on(:ok) do |user|
              @invitation&.accept!(user)
              process_after_success_registration(user)
            end

            on(:invalid) do
              if params[:user][:invitation_token].present?
                @invitation = find_invitation_by_token(params[:user][:invitation_token])
              end
              flash.now[:alert] = t("error", scope: "decidim.devise.registrations.create")
              render :new
            end
          end
        end

        def institutions
          @institutions ||= Decidim::Volunteering::Institutions::Institution.where(organization: current_organization)
        end

        def invitation
          @invitation
        end

        private

        def find_invitation_by_token(token)
          Decidim::Volunteering::Institutions::Invitation
            .joins(:institution)
            .where(invitation_token: token)
            .where(decidim_volunteering_institutions: { organization: current_organization })
            .first
        end
      end
    end
  end
end
