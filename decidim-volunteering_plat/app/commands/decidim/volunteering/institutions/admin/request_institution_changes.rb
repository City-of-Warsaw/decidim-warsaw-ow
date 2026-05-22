# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class RequestInstitutionChanges < Decidim::Command
          def initialize(institution, current_user, comment)
            @institution = institution
            @current_user = current_user
            @comment = comment
          end

          def call
            return broadcast(:invalid) unless can_request_changes?
            return broadcast(:invalid_comment) if comment.blank?

            transaction do
              request_changes!
              send_notification!
            end

            broadcast(:ok)
          end

          private

          attr_reader :institution, :current_user, :comment

          def can_request_changes?
            current_user.admin?
          end

          def request_changes!
            Decidim.traceability.perform_action!(
              :request_changes,
              institution,
              current_user,
              comment: comment
            ) do
              institution.update!(
                status: Enums::InstitutionStatus::REQUIRES_VALIDATION,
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
