# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      module FilterableHelper

        def admin_filter_selector(i18n_ctx = nil)
          render partial: "decidim/repository/admin/files/filters", locals: { i18n_ctx: }
        end
      end
    end
  end
end
