# frozen_string_literal: true

module Decidim
  module FormBuilderExtended
    extend ActiveSupport::Concern
    included do

      include Volunteering::IconHelper
      include VolunteeringPlat::TooltipHelper

      def checkbox(attribute, options = {}, checked_value = "1", unchecked_value = "0")
        content_tag(:span, class: "ow-checkbox") do
          custom_label(attribute, options[:label], options[:label_options], field_before_label: true) do
            options.delete(:label)
            options.delete(:label_options)
            content_tag(:span, class: "ow-checkbox-wrapper") do
              safe_join([
                          @template.check_box(@object_name, attribute, objectify_options(options.except(:help_text)), checked_value, unchecked_value),
                          ow_icon("checkbox-checked")
                        ])
            end
          end + error_and_help_text(attribute, options)
        end
      end

      def field_with_validations(attribute, options, html_options)
        class_options = html_options || options

        if error?(attribute)
          class_options[:class] = class_options[:class].to_s
          class_options[:class] += " is-invalid-input"
        end

        help_text = options.delete(:help_text)
        prefix = options.delete(:prefix)
        postfix = options.delete(:postfix)

        class_options = add_abide_validators(attribute, options).merge(class_options)
        class_options = extract_validations(attribute, options).merge(class_options)

        content = yield(class_options)
        content += abide_error_element(attribute) if class_options[:pattern] || class_options[:required]
        custom_abide_validators = options.dig(:data, :validator)
        if custom_abide_validators
          custom_abide_validators = custom_abide_validators.split
          custom_abide_validators.each do |validator|
            content += abide_custom_error_element(attribute, validator)
          end
        end
        content = content.html_safe

        if options[:help_text_bottom]
          html = error_and_help_text(attribute, options.merge(help_text:))
          wrap_prefix_and_postfix(content, prefix, postfix) + html
        else
          html = help_text(options.merge(help_text:))
          html += wrap_prefix_and_postfix(content, prefix, postfix)
          html + error_message_for(attribute, options)
        end
      end

      def abide_error_element(attribute, content_tag_options = {})
        defaults = []
        defaults << :"decidim.forms.errors.#{object.class.model_name.i18n_key}.#{attribute}"
        defaults << :"decidim.forms.errors.#{attribute}"
        defaults << :"forms.errors.#{attribute}"
        defaults << :"decidim.forms.errors.error"

        options = { count: 1, default: defaults }

        text = I18n.t(defaults.shift, **options)
        content_tag(:span, text, class: "form-error", **content_tag_options)
      end

      def add_abide_validators(attribute, options)
        max_length = options[:maxlength] || length_for_attribute(attribute, :maximum)

        validators = (options.dig(:data, :validator) || "").split
        validators << "max_length" if max_length.present?
        if validators.any?
          data_attribute = options[:data] || {}
          options[:data] = data_attribute.merge(validator: validators.join(" "))
        end
        options
      end

      # Private: Builds a Hash of options to be injected at the HTML output as
      # HTML5 validations.
      #
      # attribute - The String name of the attribute to extract the validations.
      # options - A Hash of options to extract validations.
      #
      # Returns a Hash.
      def extract_validations(attribute, options)
        min_length = options.delete(:minlength) || length_for_attribute(attribute, :minimum) || 0
        max_length = options.delete(:maxlength) || length_for_attribute(attribute, :maximum)

        validation_options = {}
        validation_options[:required] = options[:required] || attribute_required?(attribute)
        validation_options[:minlength] ||= min_length if min_length.to_i.positive?
        validation_options[:maxlength] ||= max_length if max_length.to_i.positive?
        validation_options
      end

      def collection_radio_buttons(attribute, collection, value_attribute, text_attribute, options = {}, html_options = {})
        content = super
        if options[:radio_group].present?
          radio_group_classes = "ow-radio-group"
          radio_group_extra_classes = options.dig(:radio_group, :class)
          radio_group_classes += " #{radio_group_extra_classes}" if radio_group_extra_classes.present?
          content = content_tag(:div, super, class: radio_group_classes)
        end
        error_and_help_text(attribute, options) + content
      end

      def upload_help(record, attribute, options = {})
        humanizer = FileValidatorHumanizer.new(record, attribute)

        help_scope = if options[:help_i18n_scope].present?
                       options[:help_i18n_scope]
                     elsif humanizer.uploader.is_a?(Decidim::ImageUploader)
                       "decidim.forms.file_help.image"
                     else
                       "decidim.forms.file_help.file"
                     end

        help_messages = if options[:help_i18n_messages].is_a?(Array)
                          Array(options[:help_i18n_messages])
                        else
                          %w(message_1 message_2)
                        end

        extra_help_messages = options[:extra_help_messages].is_a?(Array) ? options[:extra_help_messages] : []

        help_messages = help_messages.each.map { |msg| I18n.t(msg, scope: help_scope) } + humanizer.messages
        help_messages += extension_allowlist_help(options[:extension_allowlist]) if options[:extension_allowlist]
        help_messages += image_dimensions_help(options[:dimensions_info]) if options[:dimensions_info]
        help_messages + extra_help_messages
      end

      def translated(type, name, options = {})
        return translated_one_locale(type, name, locales.first, options.merge(label: (options[:label] || label_for(name)))) if locales.count == 1

        tabs_id = sanitize_tabs_selector(options[:tabs_id] || "#{object_name}-#{name}-tabs")

        label_tabs = content_tag(:div, class: "label--tabs") do
          field_label = label_i18n(name, options[:label] || label_for(name), required: options[:required])

          language_selector = "".html_safe
          language_selector = create_language_selector(locales, tabs_id, name) if options[:label] != false

          safe_join [field_label, language_selector]
        end

        hashtaggable = options.delete(:hashtaggable)
        tabs_content = content_tag(:div, class: "tabs-content", data: { tabs_content: tabs_id }) do
          locales.each_with_index.inject("".html_safe) do |string, (locale, index)|
            tab_content_id = "#{tabs_id}-#{name}-panel-#{index}"
            required = options[:required] && I18n.default_locale.to_s == locale
            validators = %w(default_locale_required)
            data_attribute = options[:data] || {}
            data_attribute = data_attribute.merge({ validator: validators.join(" ") })
            string + content_tag(:div, class: tab_element_class_for("panel", index), id: tab_content_id, "aria-hidden": tab_attr_aria_hidden_for(index)) do
              if hashtaggable
                html = hashtaggable_text_field(type, name, locale, options.merge(label: false, required:, data: data_attribute))
              elsif type.to_sym == :editor
                html = send(type, name_with_locale(name, locale), options.merge(label: false, hashtaggable:, required:, data: data_attribute))
              else
                html = send(type, name_with_locale(name, locale), options.merge(label: false, required:, data: data_attribute))
              end
              html
            end
          end
        end

        safe_join [label_tabs, tabs_content]
      end

      def hashtaggable_text_field(type, name, locale, options = {})
        options[:hashtaggable] = true if type.to_sym == :editor

        content_tag(:div) do
          if options[:value]
            send(type, name_with_locale(name, locale), options.merge(label: options[:label], value: options[:value][locale]))
          else
            send(type, name_with_locale(name, locale), options.merge(label: options[:label]))
          end
        end
      end

      def required_indicator
        visible_title = content_tag(:span, "*", "aria-hidden": true)
        screenreader_title = content_tag(
          :span,
          I18n.t("required", scope: "forms"),
          class: "sr-only"
        )
        with_tooltip(I18n.t("required", scope: "forms"), options.merge(class: "top", tabindex: -1)) do
          content_tag(
            :span,
            visible_title + screenreader_title,
            class: "label-required"
          )
        end.html_safe
      end

      # Decidim 0.30 dropped the Foundation grid wrapper. Prefix and postfix
      # are still passed through field options, so keep the previous markup
      # when they are present and return the field unchanged otherwise.
      def wrap_prefix_and_postfix(content, prefix_options, postfix_options)
        prefix = tag_from_options("prefix", prefix_options)
        postfix = tag_from_options("postfix", postfix_options)
        return content if prefix.blank? && postfix.blank?

        content_tag(:span, safe_join([prefix, content, postfix]), class: "row collapse")
      end

      def help_text(options = {})
        html = ""
        html += content_tag(:span, options[:help_text], class: "help-text") if options[:help_text]
        html.html_safe
      end

      def error_message_for(attribute, options = {})
        html = ""
        html += error_for(attribute, options) || ""
        html.html_safe
      end

      def abide_custom_error_element(attribute, validator)
        defaults = []
        defaults << :"activemodel.errors.models.#{object.class.model_name.i18n_key}.attributes.#{attribute}.#{validator}"
        defaults << :"activemodel.errors.models.#{object.class.model_name.i18n_key}.#{validator}"
        defaults << :"activemodel.errors.messages.#{validator}"
        defaults << :"decidim.forms.errors.#{object.class.model_name.i18n_key}.#{attribute}.#{validator}"
        defaults << :"decidim.forms.errors.#{attribute}.#{validator}"
        defaults << :"forms.errors.#{attribute}.#{validator}"
        defaults << :"decidim.forms.errors.error.#{validator}"

        options = { count: 1, default: defaults }

        text = I18n.t(defaults.shift, **options)
        content_tag(:span, text, class: "form-error", data: { form_error_on: validator })
      end
    end
  end
end
