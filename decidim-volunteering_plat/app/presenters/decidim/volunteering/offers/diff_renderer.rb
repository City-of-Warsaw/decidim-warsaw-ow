# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class DiffRenderer < BaseDiffRenderer

        def diff
          # Current offer (revision) with its questionnaire
          current_offer = version.as_json(
            include: [:categories, :tasks, :positions, :additional_requirements, :extra_benefits],
            except: [:status]
          ).merge(questions: version.questionnaire&.questions&.as_json || []).as_json
          
          # Previous offer (parent/main) with its questionnaire
          previous_offer = version.parent_offer.as_json(
            include: [:categories, :tasks, :positions, :additional_requirements, :extra_benefits],
            except: [:status]
          ).merge(questions: version.parent_offer.questionnaire&.questions&.as_json || []).as_json

          generate_changeset(previous_offer, current_offer, attribute_types.keys.map(&:to_s)).inject({}) do |diff, (attribute, values)|
            attribute = attribute.to_sym
            type = attribute_types[attribute]

            if type.blank?
              diff
            else
              parse_changeset(attribute, values, type, diff)
            end
          end
        end

        private

        def attribute_types
          {
            title: :i18n,
            description: :i18n,
            visibility_start_date: :date,
            visibility_end_date: :date,
            registration_method: :registration_method,
            registration_extra_data: :string,
            offer_types: :offer_types,
            recipients: :recipients,
            place_name: :string,
            address_street: :string,
            address_number: :string,
            address_premises: :string,
            address_postal_code: :string,
            address_city: :string,
            address_district: :district,
            location_type: :location_type,
            categories: :i18n_title,
            districts: :districts,
            engagement_time: :engagement_times,
            engagement_time_guidelines: :i18n,
            group_min_size: :string,
            group_max_size: :string,
            modules: :modules,
            status: :string,
            volunteer_age: :age,
            volunteer_benefits: :benefits,
            extra_benefits: :i18n_title,
            positions_enabled: :string,
            additional_requirements: :i18n_title,
            tasks: :i18n_title,
            positions: :i18n_title,
            contact_phone_number: :string,
            contact_email: :string,
            questions: :questions
          }
        end

        def parse_benefits(attribute, values, type, diff)
          parse_i18n_list(attribute, values, type, diff, "decidim.volunteering.offers.type_of_benefits")
        end

        def parse_district(attribute, values, type, diff)
          parse_i18n_string(attribute, values, type, diff, "decidim.volunteering_plat.districts.warsaw")
        end

        def parse_districts(attribute, values, type, diff)
          parse_i18n_list(attribute, values, type, diff, "decidim.volunteering_plat.districts.warsaw")
        end

        def parse_modules(attribute, values, type, diff)
          parse_i18n_list(attribute, values, type, diff, "decidim.volunteering.offers.type_of_modules")
        end

        def parse_engagement_times(attribute, values, type, diff)
          parse_i18n_string(attribute, values, type, diff, "decidim.volunteering.offers.engagement_times")
        end

        def parse_offer_types(attribute, values, type, diff)
          parse_i18n_list(attribute, values, type, diff, "decidim.volunteering.offers.type_of_offers")
        end

        def parse_recipients(attribute, values, type, diff)
          parse_i18n_list(attribute, values, type, diff, "decidim.volunteering.offers.type_of_recipients")
        end

        def parse_volunteer_age(attribute, values, type, diff)
          values = values.map { |value| Decidim::Volunteering::Offer::VOLUNTEER_AGE.key(value) }
          parse_i18n_string(attribute, values, type, diff, "decidim.volunteering.offers.volunteer_age")
        end

        def parse_registration_method(attribute, values, type, diff)
          parse_i18n_string(attribute, values, type, diff, "decidim.volunteering.offers.registration_method")
        end

        def parse_location_type(attribute, values, type, diff)
          parse_i18n_string(attribute, values, type, diff, "decidim.volunteering.offers.type_of_location")
        end

        def parse_i18n_title(attribute, values, type, diff)
          return unless diff

          old_value = values[0].map { |value| translated_attribute(value["title"]) }
          new_value = values[1].map { |value| translated_attribute(value["title"]) }

          diff.update(
            attribute => {
              type:,
              label: I18n.t(attribute, scope: i18n_scope),
              old_value: old_value.join(", "),
              new_value: new_value.join(", ")
            }
          )
        end

        def parse_date(attribute, values, type, diff)
          return unless diff

          diff.update(
            attribute => {
              type:,
              label: I18n.t(attribute, scope: i18n_scope),
              old_value: I18n.l(values[0].to_date),
              new_value: I18n.l(values[1].to_date)
            }
          )
        end

        def parse_changeset(attribute, values, type, diff)
          return parse_i18n_changeset(attribute, values, type, diff) if [:i18n, :i18n_html].include?(type)

          return parse_scope_changeset(attribute, values, type, diff) if type == :scope
          return parse_user_group_changeset(attribute, values, type, diff) if type == :user_group
          return parse_date(attribute, values, type, diff) if type == :date
          return parse_benefits(attribute, values, type, diff) if type == :benefits
          return parse_district(attribute, values, type, diff) if type == :district
          return parse_districts(attribute, values, type, diff) if type == :districts
          return parse_engagement_times(attribute, values, type, diff) if type == :engagement_times
          return parse_offer_types(attribute, values, type, diff) if type == :offer_types
          return parse_recipients(attribute, values, type, diff) if type == :recipients
          return parse_i18n_title(attribute, values, type, diff) if type == :i18n_title
          return parse_modules(attribute, values, type, diff) if type == :modules
          return parse_registration_method(attribute, values, type, diff) if type == :registration_method
          return parse_location_type(attribute, values, type, diff) if type == :location_type
          return parse_volunteer_age(attribute, values, type, diff) if type == :age
          return parse_questions(attribute, values, type, diff) if type == :questions

          diff.update(
            attribute => {
              type:,
              label: I18n.t(attribute, scope: i18n_scope),
              old_value: values[0],
              new_value: values[1]
            }
          )
        end

        def parse_i18n_changeset(attribute, values, type, diff)
          return unless diff
          
          old_value = values[0] || {}
          new_value = values[1] || {}
          
          # Get all available locales
          locales = (old_value.keys + new_value.keys).uniq
          
          diff.update(
            attribute => {
              type:,
              label: I18n.t(attribute, scope: i18n_scope),
              old_value: old_value,
              new_value: new_value,
              locales: locales
            }
          )
        end

        def parse_scope_changeset(attribute, values, type, diff)
          # Simple fallback for scope changes if needed
          return unless diff
          
          diff.update(
            attribute => {
              type:,
              label: I18n.t(attribute, scope: i18n_scope),
              old_value: values[0],
              new_value: values[1]
            }
          )
        end

        def parse_user_group_changeset(attribute, values, type, diff)
          # Simple fallback for user group changes if needed
          return unless diff
          
          diff.update(
            attribute => {
              type:,
              label: I18n.t(attribute, scope: i18n_scope),
              old_value: values[0],
              new_value: values[1]
            }
          )
        end

        def parse_i18n_string(attribute, values, type, diff, scope)
          return unless diff

          old_value = values[0].present? ? I18n.t(values[0], scope:) : nil
          new_value = values[1].present? ? I18n.t(values[1], scope:) : nil

          diff.update(
            attribute => {
              type:,
              label: I18n.t(attribute, scope: i18n_scope),
              old_value: old_value,
              new_value: new_value
            }
          )
        end

        def parse_i18n_list(attribute, values, type, diff, scope)
          return unless diff

          old_value = values.first.map { |value| I18n.t(value, scope:) }
          new_value = values.last.map { |value| I18n.t(value, scope:) }

          diff.update(
            attribute => {
              type:,
              label: I18n.t(attribute, scope: i18n_scope),
              old_value: old_value.join(", "),
              new_value: new_value.join(", ")
            }
          )
        end

        def parse_questions(attribute, values, type, diff)
          return unless diff

          old_questions = values.first || []
          new_questions = values.last || []
          
          # Compare questions by their essential attributes (position, body, type) rather than IDs
          # This handles the case where revision offers have different question IDs than main offers
          old_question_data = old_questions.map do |q|
            {
              position: q["position"],
              body: q["body"],
              question_type: q["question_type"],
              mandatory: q["mandatory"]
            }
          end
          
          new_question_data = new_questions.map do |q|
            {
              position: q["position"],
              body: q["body"],
              question_type: q["question_type"],
              mandatory: q["mandatory"]
            }
          end
          
          # Check if there are any changes
          questions_changed = old_question_data.sort_by { |q| q[:position] } != new_question_data.sort_by { |q| q[:position] }
          
          if questions_changed
            diff.update(
              attribute => {
                type: :string,
                label: I18n.t("decidim.volunteering.offers.registration_form_label"),
                old_value: I18n.t("decidim.volunteering.offers.questions_count", count: old_questions.count),
                new_value: I18n.t("decidim.volunteering.offers.questions_modified_info", count: new_questions.count)
              }
            )
          end
        end

        def compare_array_of_objects(old_list, new_list, compare_keys = [])

          extract_data = ->(arr) do
            slice_keys = compare_keys.any? ? compare_keys : arr&.first&.keys
            (arr || []).map { |item| item.slice(*slice_keys) }.map { |item| item.to_a.sort }
          end

          [old_list, new_list] if extract_data.call(old_list) != extract_data.call(new_list)
        end

        def compare_objects(old_obj, new_obj, compare_key)
          changes = {}
          (old_obj.keys | new_obj.keys).each do |key|
            old_val = old_obj[key]
            new_val = new_obj[key]

            if old_val.is_a?(Hash) && new_val.is_a?(Hash)
              nested_changes = compare_objects(old_val, new_val, compare_key)
              changes[key.to_s] = [old_val, new_val] unless nested_changes.empty?
            elsif old_val != new_val
              changes[key.to_s] = [old_val, new_val]
            end
          end
          changes
        end

        def generate_changeset(old_data, new_data, sort_order = [])
          ignored_keys = ["created_at", "updated_at", "id", "organization_id", "visits"]

          changeset = {}

          (old_data.keys | new_data.keys).each do |key|
            next if ignored_keys.include?(key.to_s)

            old_value = old_data[key]
            new_value = new_data[key]

            if old_value.is_a?(Array) && new_value.is_a?(Array)
              hash_list = old_value.all? { |value| value.is_a?(Hash) } && new_value.all? { |v| v.is_a?(Hash) }

              next if hash_list

              changeset[key.to_s] = [old_value, new_value] if old_value != new_value

            elsif old_value.is_a?(Hash) && new_value.is_a?(Hash)
              nested_changes = compare_objects(old_value, new_value, key)
              changeset[key.to_s] = [old_value, new_value] unless nested_changes.empty?

            elsif old_value != new_value
              changeset[key.to_s] = [old_value, new_value]
            end
          end

          extra_benefits_changes = compare_array_of_objects(old_data["extra_benefits"], new_data["extra_benefits"], %w(title))
          additional_requirements_changes = compare_array_of_objects(old_data["additional_requirements"], new_data["additional_requirements"], %w(title))
          positions_changes = compare_array_of_objects(old_data["positions"], new_data["positions"], %w(title))
          categories_changes = compare_array_of_objects(old_data["categories"], new_data["categories"], %w(title))
          tasks_changes = compare_array_of_objects(old_data["tasks"], new_data["tasks"], %w(title))
          question_changes = compare_array_of_objects(old_data["questions"], new_data["questions"], %w(body description))

          changeset["extra_benefits"] = extra_benefits_changes if extra_benefits_changes
          changeset["additional_requirements"] = additional_requirements_changes if additional_requirements_changes
          changeset["categories"] = categories_changes if categories_changes
          changeset["positions"] = positions_changes if positions_changes
          changeset["tasks"] = tasks_changes if tasks_changes
          changeset["questions"] = question_changes if question_changes

          sorted_keys = sort_order & changeset.keys
          remaining_keys = changeset.keys - sorted_keys
          final_keys = sorted_keys + remaining_keys.sort

          final_keys.index_with { |k| changeset[k] }
        end

        def i18n_scope
          "activemodel.attributes.volunteering_offer"
        end
      end
    end
  end
end
