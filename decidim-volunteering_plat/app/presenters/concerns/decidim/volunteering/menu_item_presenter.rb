# frozen_string_literal: true

module Decidim
  module Volunteering
    module MenuItemPresenter
      extend ActiveSupport::Concern

      include IconHelper

      included do

        delegate :ow_icon_name, to: :@menu_item

        def composed_label
          return label if icon_name.blank? && ow_icon_name.blank?

          if ow_icon_name.present?
            return ow_icon(ow_icon_name) + label
          end

          icon_name.present? ? icon(icon_name) + label : label
        end
      end
    end
  end
end
