# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class CreateMenu < Decidim::Commands::CreateResource
        fetch_form_attributes :title, :organization, :user

        protected

        def resource_class = Decidim::Cms::Navigations::Menu
      end
    end
  end
end
