# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class ResetInstitutionCountdown < Decidim::Command
          def initialize(institution, current_user)
            @institution = institution
            @current_user = current_user
          end

          def call
            return broadcast(:invalid) unless can_reset_countdown?

            transaction do
              reset_countdown!
            end

            broadcast(:ok)
          end

          private

          attr_reader :institution, :current_user

          def can_reset_countdown?
            current_user.admin?
          end

          def reset_countdown!
            Decidim.traceability.perform_action!(
              :reset_countdown,
              institution,
              current_user
            ) do
              institution.update!(
                verification_date: Time.current,
                status: :confirmed,
                verifier: current_user
              )
            end
          end
        end
      end
    end
  end
end
