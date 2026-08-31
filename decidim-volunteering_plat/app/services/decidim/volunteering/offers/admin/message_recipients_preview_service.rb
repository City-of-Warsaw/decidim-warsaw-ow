# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Builds preview payload (count, title, details) for message recipients by criteria.
        # Details structure mirrors DocumentGenerationRecipientsPreview / repository share UI.
        class MessageRecipientsPreviewService
          I18N_SCOPE = "decidim.volunteering.offers.admin.messages.recipients_preview"
          APPLICATION_STATUS_I18N_SCOPE = "decidim.volunteering.offers.user_applications.statuses"
          STATE_READY = "ready"
          STATE_EMPTY = "empty"
          STATE_CRITERIA_REQUIRED = "criteria_required"

          def self.call(**args)
            new(**args).call
          end

          def initialize(offer:, selection_mode: nil, application_statuses: [], position_ids: [], task_team_ids: [], offer_tag_ids: [])
            @offer = offer
            @selection_mode = selection_mode.to_s
            @application_statuses = resolved_application_statuses(application_statuses)
            @position_ids = all_mode? ? [] : Array(position_ids).compact_blank
            @task_team_ids = all_mode? ? [] : Array(task_team_ids).compact_blank
            @offer_tag_ids = all_mode? ? [] : Array(offer_tag_ids).compact_blank
          end

          def call
            return criteria_required_payload if criteria_required?

            count = recipients.count
            empty = count.zero?
            {
              state: empty ? STATE_EMPTY : STATE_READY,
              count: count,
              title: empty ? I18n.t("title_none", scope: I18N_SCOPE) : I18n.t("title", scope: I18N_SCOPE, count: count),
              description: nil,
              details: build_details(empty: empty)
            }
          end

          private

          attr_reader :offer, :selection_mode, :application_statuses, :position_ids, :task_team_ids, :offer_tag_ids

          def all_mode?
            selection_mode == MessageForm::SELECTION_MODE_ALL
          end

          def criteria_required?
            !all_mode? && filters_empty?
          end

          def filters_empty?
            application_statuses.empty? &&
              normalized_ids(position_ids).empty? &&
              normalized_ids(task_team_ids).empty? &&
              normalized_ids(offer_tag_ids).empty?
          end

          def criteria_required_payload
            {
              state: STATE_CRITERIA_REQUIRED,
              count: 0,
              title: I18n.t("select_criteria_title", scope: I18N_SCOPE),
              description: I18n.t("select_criteria", scope: I18N_SCOPE),
              details: nil
            }
          end

          def resolved_application_statuses(application_statuses)
            return MessageForm::SEND_TO_ALL_APPLICATION_STATUSES.dup if all_mode?

            Array(application_statuses).compact_blank.map(&:to_s)
          end

          def recipients
            MessageRecipientsQuery.call(
              offer: offer,
              application_statuses: application_statuses,
              position_ids: position_ids,
              task_team_ids: task_team_ids,
              offer_tag_ids: offer_tag_ids
            )
          end

          def build_details(empty: false)
            sections = [
              {
                heading: I18n.t("scope_heading", scope: I18N_SCOPE),
                items: scope_items
              }
            ]

            condition_items = additional_condition_items
            if condition_items.present?
              sections << {
                heading: I18n.t("additional_conditions_heading", scope: I18N_SCOPE),
                items: condition_items
              }
            end

            {
              sections: sections,
              footer: I18n.t(empty ? "empty_note" : "send_note", scope: I18N_SCOPE)
            }
          end

          def scope_items
            if application_statuses.empty?
              [I18n.t("scope_all_applicants", scope: I18N_SCOPE)]
            else
              status_labels = application_statuses.map do |status|
                I18n.t(status, scope: APPLICATION_STATUS_I18N_SCOPE)
              end

              [
                I18n.t(
                  "scope_status_item",
                  scope: I18N_SCOPE,
                  status: status_labels.join(", ")
                )
              ]
            end
          end

          def additional_condition_items
            items = []

            position_names = names_for_positions
            items << format_dimension(:positions, position_names) if position_names.any?

            task_team_names = names_for_task_teams
            items << format_dimension(:task_teams, task_team_names) if task_team_names.any?

            tag_names = names_for_tags
            items << format_dimension(:tags, tag_names) if tag_names.any?

            items
          end

          def names_for_positions
            normalized_ids(position_ids).filter_map do |id|
              position = Decidim::Volunteering::Position.find_by(id: id)
              next unless position

              translated_attribute(position.title)
            end.compact_blank
          end

          def names_for_task_teams
            normalized_ids(task_team_ids).filter_map do |id|
              Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id: id)&.name
            end.compact_blank
          end

          def names_for_tags
            normalized_ids(offer_tag_ids).filter_map do |id|
              Decidim::Volunteering::Offers::OfferTag.find_by(id: id)&.name
            end.compact_blank
          end

          def format_dimension(dimension_key, names)
            "#{I18n.t("dimension.#{dimension_key}", scope: I18N_SCOPE)}: #{names.join(", ")}"
          end

          def normalized_ids(ids)
            Array(ids).compact_blank.map(&:to_i)
          end

          def translated_attribute(attribute)
            return "" unless attribute

            if attribute.is_a?(Hash)
              attribute[I18n.locale.to_s] || attribute[I18n.default_locale.to_s] || attribute.values.first
            else
              attribute.to_s
            end
          end
        end
      end
    end
  end
end
