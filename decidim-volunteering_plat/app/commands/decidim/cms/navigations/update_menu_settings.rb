# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class UpdateMenuSettings < Command
        def initialize(form)
          @form = form
        end

        def call
          return broadcast(:invalid) if @form.invalid?

          transaction do
            update_header_menu!
            update_footer_menu!
          end

          broadcast(:ok)
        end

        private

        def update_header_menu!
          unset_current_header_menu!
          set_new_header_menu!
        end

        def update_footer_menu!
          unset_current_footer_menu!
          set_new_footer_menu!
        end

        def unset_current_header_menu!
          current_menu = Decidim::Cms::Navigations::OrganizationHeaderMenu.new(@form.organization).query
          if current_menu
            current_menu.show_in_header = false
            current_menu.save!
          end
        end

        def set_new_header_menu!
          return if @form.site_header_menu_id.nil?

          menu = Decidim::Cms::Navigations::Menu.find(@form.site_header_menu_id)
          menu.show_in_header = true

          menu.save!
        end

        def unset_current_footer_menu!
          current_menu = Decidim::Cms::Navigations::OrganizationFooterMenu.new(@form.organization).query
          if current_menu
            current_menu.show_in_footer = false
            current_menu.save!
          end
        end

        def set_new_footer_menu!
          return if @form.site_footer_menu_id.nil?

          menu = Decidim::Cms::Navigations::Menu.find(@form.site_footer_menu_id)
          menu.show_in_footer = true

          menu.save!
        end
      end
    end
  end
end
