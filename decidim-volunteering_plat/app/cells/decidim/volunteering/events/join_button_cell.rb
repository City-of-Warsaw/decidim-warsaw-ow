# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class JoinButtonCell < Decidim::ViewModel
        include Decidim::VolunteeringPlat::UserHelper

        def has_required_age?
          return true if current_user.organizer?

          return false if current_user&.additional_data&.birth_date.blank?

          calculate_age(current_user&.additional_data&.birth_date) >= model.age if current_user.volunteer?
        end

        def has_required_role?
          model.recipients.member?(current_user.roles.first)
        end

        def private_data_not_set?
          return false if current_user.nil? || current_user.additional_data.nil?

          !current_user.additional_data.user_personal_data_complete?
        end

        def render_popup?
          @options.fetch(:render_popup, true)
        end
      end
    end
  end
end
