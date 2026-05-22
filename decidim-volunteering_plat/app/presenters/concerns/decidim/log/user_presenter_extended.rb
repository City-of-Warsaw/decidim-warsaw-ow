# frozen_string_literal: true

module Decidim
  module Log
    module UserPresenterExtended
      extend ActiveSupport::Concern

      included do
        def present_user
          return h.content_tag(:span, present_user_name, class: "logs__log__author") if user.blank? || user.deleted?

          h.link_to(
            present_user_name,
            user_path,
            class: "logs__log__author",
            title: "@#{user.nickname}"
          )
        end

        def present_user_name
          if user.nil? || user&.deleted?
            user_name = I18n.t("decidim.profile.deleted")
          elsif user&.additional_data&.first_name && user&.additional_data&.last_name
            user_name = "#{user.additional_data.first_name} #{user.additional_data.last_name}"
          else
            user_name = user.nickname
          end

          "#{user_name} (ID: #{user&.id})"
        end
      end
    end
  end
end
