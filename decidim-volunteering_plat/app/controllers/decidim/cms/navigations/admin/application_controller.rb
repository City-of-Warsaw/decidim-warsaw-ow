# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      # This controller is the abstract class from which all other controllers of
      # this engine inherit.
      #
      # Note that it inherits from `Decidim::Components::BaseController`, which
      # override its layout and provide all kinds of useful methods.
      module Admin
        class ApplicationController < Decidim::Admin::ApplicationController
          def permission_class_chain
            [::Decidim::Cms::Navigations::Permissions] + super
          end

          def permission_scope
            :admin
          end
        end
      end
    end
  end
end
