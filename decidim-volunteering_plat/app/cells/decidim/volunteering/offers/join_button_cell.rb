# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class JoinButtonCell < Decidim::ViewModel

        include Decidim::VolunteeringPlat::UserHelper

        def can_join?
          return false unless current_user.present?
          return false unless current_user.additional_data.present?

          # If birth_date is nil, user cannot join
          return false if current_user.additional_data.birth_date.nil?

          # If user is a volunteer, check age requirement
          if current_user.volunteer?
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

        private

        def incomplete_profile_popup
          render :incomplete_profile_popup
        end
      end
    end
  end
end
