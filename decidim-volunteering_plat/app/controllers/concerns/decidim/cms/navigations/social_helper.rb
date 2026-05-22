# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      module SocialHelper
        extend ActiveSupport::Concern

        included do
          helper_method :has_any_social?

          def has_any_social?
            current_organization.twitter_handler.present? ||
              current_organization.facebook_handler.present? ||
              current_organization.instagram_handler.present? ||
              current_organization.youtube_handler.present?
          end
        end
      end
    end
  end
end
