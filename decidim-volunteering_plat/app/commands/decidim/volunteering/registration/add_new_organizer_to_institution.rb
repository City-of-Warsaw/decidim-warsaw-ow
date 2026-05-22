# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class AddNewOrganizerToInstitution < Decidim::Command

        include Decidim::VolunteeringPlat::DataFormattingHelper

        include UserCreator

        def initialize(form, invitation = nil)
          @form = form
          @invitation = invitation
          form.name = form.first_name
        end

        def call
          if form.invalid?
            user = User.has_pending_invitations?(form.current_organization.id, form.email)
            user.invite!(user.invited_by) if user
            return broadcast(:invalid)
          end

          transaction do
            create_user
            create_user_additional_data
            subscribe_to_bulletin_list
            notify_existing_coordinators
          end

          broadcast(:ok, @user)
        rescue ActiveRecord::RecordInvalid
          broadcast(:invalid)
        end

        private

        def consents
          {
            rodo: @form.rodo,
            presidential_agreement: @form.presidential_agreement,
          }
        end

        def create_user_additional_data
          base_attributes = {
            first_name: form.first_name,
            last_name: form.last_name,
            phone_number: form.organizer_phone_number,
            given_consents:,
            user: @user,
            institution: institution,
            organization: form.current_organization,
          }
          Decidim::Volunteering::Accounts::UserAdditionalData.create!(base_attributes)
        end

        def institution
          Decidim::Volunteering::Institutions::Institution.active.find_by!(decidim_organization_id: @form.current_organization.id, id: @form.institution_id)
        end

        def notify_existing_coordinators
          # Get all existing coordinators of the institution (excluding the new one)
          existing_coordinators = institution.organizers
                                             .includes(:user)
                                             .where.not(decidim_user_id: @user.id)
                                             .map(&:user)
                                             .compact
                                             .reject { |u| u.deleted_at.present? }

          new_coordinator_data = Decidim::Volunteering::Accounts::UserAdditionalData.find_by(
            user: @user,
            institution: institution
          )

          return unless new_coordinator_data

          # Send email to all existing coordinators - this email cannot be turned off
          existing_coordinators.each do |coordinator|
            Decidim::Volunteering::Institutions::Admin::CoordinatorJoinedMailer
              .notify_existing_coordinators(coordinator, new_coordinator_data, institution)
              .deliver_later
          end
        end
      end
    end
  end
end
