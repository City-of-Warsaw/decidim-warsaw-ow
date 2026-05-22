# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class RejectInstitution < Decidim::Command
          def initialize(institution, current_user, comment)
            @institution = institution
            @current_user = current_user
            @comment = comment
          end

          def call
            return broadcast(:invalid) unless can_reject?
            return broadcast(:invalid_comment) if comment.blank?

            transaction do
              reject_institution!
              send_notification!
            end

            broadcast(:ok)
          end

          private

          attr_reader :institution, :current_user, :comment

          def can_reject?
            current_user.admin? && 
            institution.status.in?([Enums::InstitutionStatus::NEW,
                                    Enums::InstitutionStatus::REQUIRES_VALIDATION,
                                    Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION])
          end

          def reject_institution!
            Decidim.traceability.perform_action!(
              :reject,
              institution,
              current_user,
              comment: comment
            ) do
              institution.update!(
                status: :rejected,
                verification_date: Time.current,
                verification_comment: comment,
                verifier: current_user
              )
            end
          end

          def send_notification!
            Decidim::Volunteering::Institutions::Admin::InstitutionVerificationMailer
              .institution_changes_requested(institution: institution, verifier: current_user, comment: comment)
              .deliver_later
          end
        end
      end
    end
  end
end
