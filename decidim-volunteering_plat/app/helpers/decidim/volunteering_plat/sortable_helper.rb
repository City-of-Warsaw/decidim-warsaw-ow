# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module SortableHelper

      def sort_dropdown(i18n_ctx = nil)
        render partial: "decidim/shared/sort", locals: { i18n_ctx: }
      end

      def dropdown_submenu(options)
        options.map do |value|
          content_tag(:li) do
            value
          end
        end.join.html_safe
      end

      def dropdown_submenu_options(i18n_ctx)
        i18n_scope = sortable_i18n_scope_from_ctx(i18n_ctx)

        sort_options.map { |sort_option| sort_link_value(sort_option, sort_direction(sort_option), i18n_scope)}
      end

      def sort_link_value(sort_option, value, i18n_scope)
        link_to(i18n_sort_label(sort_option, i18n_scope), query_params_with(:sort => sort_key_from_name(sort_option), :sort_dir => value), class: "ow-button ow-button-link")
      end

      def i18n_sort_label(sort_option, i18n_scope)
        t("#{i18n_scope}.#{sort_option}.label")
      end

      def sortable_i18n_scope_from_ctx(i18n_ctx)
        i18n_scope = "decidim.sort"
        i18n_scope += ".#{i18n_ctx}" if i18n_ctx
        i18n_scope
      end

      def sort_direction(sort_option)
        sort_option[sort_option.to_s.rindex("_") + 1..]
      end

      def sort_key_from_name(sort_name)
        sort_name.slice(0..sort_name.to_s.rindex("_") - 1)
      end

      def sort_option_label_from_params(sort_name = "", sort_dir = "", i18n_ctx)
        return i18n_sort_label(default_sort_option || sort_options.first, sortable_i18n_scope_from_ctx(i18n_ctx)) unless sort_name && sort_dir

        name = [sort_name, sort_dir].join("_")
        i18n_sort_label(name, sortable_i18n_scope_from_ctx(i18n_ctx))
      end

      def sort_name_param_value
        params[:sort]
      end

      def sort_dir_param_value
        dir = params[:sort_dir].to_s
        Decidim::ALLOWED_SORT_DIRECTIONS.include?(dir) ? dir : nil
      end
    end
  end
end
