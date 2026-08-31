# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module TargetGroupRecipientsPreview
          module Strategies
            class OfferEvent < Base
              SCOPE_APPLICATION_STATUSES = %w[accepted in_recruitment].freeze
              TARGET_GROUP_ALL = "all"
              TARGET_GROUP_NARROW = "narrow"
              STATE_READY = "ready"
              STATE_CRITERIA_REQUIRED = "criteria_required"
              STATE_EMPTY = Base::STATE_EMPTY

              def context
                "offer_event"
              end

              def context_payload
                {
                  target_group: target_group_value,
                  state: preview_state
                }
              end

              def description
                return unless preview_state == STATE_CRITERIA_REQUIRED

                I18n.t("select_criteria", scope: i18n_scope)
              end

              def details
                return if preview_state == STATE_CRITERIA_REQUIRED

                case target_group_value
                when TARGET_GROUP_ALL
                  scoped_details
                when TARGET_GROUP_NARROW
                  scoped_details(include_conditions: true)
                end
              end

              private

              def target_group_value
                params[:target_group].presence || TARGET_GROUP_ALL
              end

              def preview_state
                return STATE_CRITERIA_REQUIRED if target_group_value == TARGET_GROUP_NARROW && narrow_criteria_empty?

                empty_or_ready_state(resolved_recipient_count)
              end

              def recipient_count
                return 0 if target_group_value == TARGET_GROUP_NARROW && narrow_criteria_empty?

                resolved_recipient_count
              end

              def resolved_recipient_count
                @resolved_recipient_count ||= OfferEventRecipientsQuery.for_criteria(
                  offer: offer,
                  allowed_application_statuses: criteria_allowed_application_statuses,
                  position_ids: criteria_position_ids,
                  task_team_ids: criteria_task_team_ids,
                  offer_tag_ids: criteria_offer_tag_ids
                ).count
              end

              def title
                return I18n.t("select_criteria_title", scope: i18n_scope) if preview_state == STATE_CRITERIA_REQUIRED

                title_with_count(recipient_count)
              end

              def criteria_allowed_application_statuses
                return [] unless target_group_value == TARGET_GROUP_NARROW

                Array(params[:allowed_application_statuses]).compact_blank.map(&:to_s)
              end

              def criteria_position_ids
                return [] unless target_group_value == TARGET_GROUP_NARROW

                normalized_ids(params[:position_ids])
              end

              def criteria_task_team_ids
                return [] unless target_group_value == TARGET_GROUP_NARROW

                normalized_ids(params[:task_team_ids])
              end

              def criteria_offer_tag_ids
                return [] unless target_group_value == TARGET_GROUP_NARROW

                normalized_ids(params[:offer_tag_ids])
              end

              def scoped_details(include_conditions: false)
                sections = [
                  {
                    heading: I18n.t("scope_heading", scope: i18n_scope),
                    items: [joined_scope_status_item]
                  }
                ]

                condition_items = narrow_condition_items if include_conditions
                if condition_items.present?
                  sections << {
                    heading: I18n.t("additional_conditions_heading", scope: i18n_scope),
                    items: condition_items
                  }
                end

                build_details(
                  sections: sections,
                  footer: I18n.t("auto_access_note", scope: i18n_scope)
                )
              end

              def scope_statuses_for_display
                selected = criteria_allowed_application_statuses
                return SCOPE_APPLICATION_STATUSES if selected.empty?

                selected
              end

              def joined_scope_status_item
                status_labels = scope_statuses_for_display.map { |status| translated_application_status(status) }

                I18n.t(
                  "scope_status_item",
                  scope: i18n_scope,
                  status: join_with_comma(status_labels)
                )
              end

              def narrow_condition_items
                items = []

                position_names = names_for_positions(params[:position_ids])
                items << format_dimension(:positions, position_names) if position_names.any?

                task_team_names = names_for_task_teams(params[:task_team_ids])
                items << format_dimension(:task_teams, task_team_names) if task_team_names.any?

                tag_names = names_for_tags(params[:offer_tag_ids])
                items << format_dimension(:tags, tag_names) if tag_names.any?

                items
              end

              def narrow_criteria_empty?
                criteria_allowed_application_statuses.empty? &&
                  normalized_ids(params[:position_ids]).empty? &&
                  normalized_ids(params[:task_team_ids]).empty? &&
                  normalized_ids(params[:offer_tag_ids]).empty?
              end
            end
          end
        end
      end
    end
  end
end
