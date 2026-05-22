# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class ApproveInstitution < Decidim::Command
          def initialize(institution, current_user)
            @institution = institution
            @current_user = current_user
          end

          def call
            return broadcast(:invalid) unless can_approve?
            return broadcast(:invalid, @institution.errors) if @institution.invalid?

            transaction do
              publish_draft_if_exists!
              approve_institution!
              send_notification!
            end

            broadcast(:ok)
          end

          private

          attr_reader :institution, :current_user

          def can_approve?
            current_user.admin? && 
            institution.status.in?([Enums::InstitutionStatus::NEW,
                                   Enums::InstitutionStatus::REQUIRES_VALIDATION,
                                   Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION,
                                   Enums::InstitutionStatus::REJECTED])
          end

          def publish_draft_if_exists!
            # Find draft version for this institution
            draft = institution.current_draft
            return unless draft.present?

            # Publish the draft changes to the main institution
            draft.publish_draft!
          end

          def approve_institution!
            Decidim.traceability.perform_action!(
              :approve,
              institution,
              current_user
            ) do
              institution.update!(
                status: :confirmed,
                verification_date: Time.current,
                verifier: current_user,
                verified_at: Time.current
              )
            end
          end

          def send_notification!
            Decidim::Volunteering::Institutions::Admin::InstitutionVerificationMailer
              .institution_approved(institution: institution, verifier: current_user)
              .deliver_later
          end
        end
      end
    end
  end
end
