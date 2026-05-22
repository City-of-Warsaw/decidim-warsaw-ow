# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class MenuSettingsForm < Form
        attribute :site_footer_menu_id, Integer
        attribute :site_header_menu_id, Integer
      end
    end
  end
end
