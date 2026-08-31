# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Builds preview payload (count, title, details) for document generation recipients.
        # Details structure mirrors TargetGroupRecipientsPreview used in file/catalog share UI.
        class DocumentGenerationRecipientsPreviewService
          I18N_SCOPE = "decidim.admin.document_generator.document_generation.recipients_preview"
          APPLICATION_STATUS_I18N_SCOPE = "decidim.volunteering.offers.user_applications.statuses"
          STATE_READY = "ready"
          STATE_EMPTY = "empty"
          STATE_STATUS_REQUIRED = "status_required"

          def self.call(**args)
            new(**args).call
          end

          def initialize(offer:, application_status: nil, position_ids: [], task_team_ids: [])
            @offer = offer
            @application_status = application_status.to_s.presence
            @position_ids = Array(position_ids).compact_blank
            @task_team_ids = Array(task_team_ids).compact_blank
          end

          def call
            return status_required_payload if application_status.blank?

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

          attr_reader :offer, :application_status, :position_ids, :task_team_ids

          def status_required_payload
            {
              state: STATE_STATUS_REQUIRED,
              count: 0,
              title: I18n.t("select_status_title", scope: I18N_SCOPE),
              description: I18n.t("select_status_description", scope: I18N_SCOPE),
              details: nil
            }
          end

          def recipients
            DocumentGenerationRecipientsQuery.call(
              offer: offer,
              application_status: application_status,
              position_ids: position_ids,
              task_team_ids: task_team_ids
            )
          end

          def build_details(empty: false)
            sections = [
              {
                heading: I18n.t("scope_heading", scope: I18N_SCOPE),
                items: [
                  I18n.t(
                    "scope_status_item",
                    scope: I18N_SCOPE,
                    status: I18n.t(application_status, scope: APPLICATION_STATUS_I18N_SCOPE)
                  )
                ]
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
              footer: I18n.t(empty ? "empty_note" : "generation_note", scope: I18N_SCOPE)
            }
          end

          def additional_condition_items
            return [] unless application_status == DocumentGenerationForm::STATUS_ACCEPTED

            items = []

            position_names = names_for_positions
            items << format_dimension(:positions, position_names) if position_names.any?

            task_team_names = names_for_task_teams
            items << format_dimension(:task_teams, task_team_names) if task_team_names.any?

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
