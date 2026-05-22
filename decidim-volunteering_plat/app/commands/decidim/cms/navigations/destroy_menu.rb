# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class DestroyMenu < Decidim::Commands::DestroyResource
        def call
          destroy_resource
          broadcast(:ok)
        end
      end
    end
  end
end
