# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class JoinButtonCell < Decidim::ViewModel

        include Decidim::VolunteeringPlat::UserHelper
        include Decidim::VolunteeringPlat::DateHelper

        def can_join?
          return false unless current_user.present?
          return false unless current_user.additional_data.present?

          # If birth_date is nil, user cannot join
          return false if current_user.additional_data.birth_date.nil?

          # If user is a volunteer, check age requirement
          if current_user.volunteer?
            return false if current_user.additional_data.age.nil?

            return current_user.additional_data.age >= model.volunteer_age
          end

          true
        end

        def private_data_not_set?
          return false if current_user.nil? || current_user.additional_data.nil?

          !current_user.additional_data.user_personal_data_complete?
        end

        def render_popup?
          @options.fetch(:render_popup) { true }
        end

        def remaining_expired?
          remaining_time_expired?(model.visibility_end_date)
        end

        def join_button_classes
          classes = ["ow-button", "ow-button-primary"]
          classes.push("pointer-events-none", "opacity-50") if remaining_expired?
          classes.join(" ")
        end

        private

        def incomplete_profile_popup
          render :incomplete_profile_popup
        end
      end
    end
  end
end
