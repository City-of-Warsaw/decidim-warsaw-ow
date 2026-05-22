# frozen_string_literal: true

module Decidim
  module Volunteering
    module Log
      class VolunteerUserPresenter < Decidim::Log::UserPresenter

        private

        def present_user
          h.content_tag(:span, present_user_name, class: "logs__log__author")
        end

        def present_user_name
          "#{extra["first_name"]&.html_safe} #{extra["last_name"]&.html_safe}"
        end
      end
    end
  end
end
