# frozen_string_literal: true

module Decidim
  module Volunteering
    module MultiFactorAuth
      # Controller for handling MFA promotion popup actions
      class MultiFactorPromotionController < Decidim::ApplicationController
        before_action :authenticate_user!

        helper Decidim::VolunteeringPlat::TagsHelper

        def remind_later
          if current_user.additional_data
            current_user.additional_data.remind_mfa_later!
            head :ok
          else
            head :unprocessable_entity
          end
        end

        def dismiss
          if current_user.additional_data
            current_user.additional_data.dismiss_mfa_promotion!
            head :ok
          else
            head :unprocessable_entity
          end
        end
      end
    end
  end
end
