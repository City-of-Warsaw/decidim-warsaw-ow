# frozen_string_literal: true

module Decidim
  module Volunteering
    module Shared
      class GalleryCell < Decidim::ViewModel

        def photos
          model.photos
        end
      end
    end
  end
end
