# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module TargetGroupRecipientsPreview
          module Strategies
            class RepositoryShare < Base
              SCOPE_APPLICATION_STATUSES = ["accepted"].freeze
              STATE_READY = "ready"
              STATE_CRITERIA_REQUIRED = "criteria_required"
              STATE_EMPTY = Base::STATE_EMPTY

              def context
                "repository_share"
              end

              def context_payload
                {
                  share: share_value,
                  state: preview_state
                }
              end

              def description
                case share_value
                when Enums::OfferRepositoryShareOption::NONE
                  I18n.t("description_none", scope: i18n_scope)
                when Enums::OfferRepositoryShareOption::NARROW
                  I18n.t("select_criteria", scope: i18n_scope) if preview_state == STATE_CRITERIA_REQUIRED
                end
              end

              def details
                return if preview_state == STATE_CRITERIA_REQUIRED

                case share_value
                when Enums::OfferRepositoryShareOption::ALL
                  scoped_details
                when Enums::OfferRepositoryShareOption::NARROW
                  scoped_details(include_conditions: true)
                end
              end

              private

              def share_value
                params[:share].presence || Enums::OfferRepositoryShareOption::NONE
              end

              def preview_state
                return STATE_CRITERIA_REQUIRED if share_value == Enums::OfferRepositoryShareOption::NARROW && narrow_criteria_empty?
                return STATE_READY if share_value == Enums::OfferRepositoryShareOption::NONE

                empty_or_ready_state(resolved_recipient_count)
              end

              def share_config
                {
                  share: share_value,
                  position_ids: normalized_ids(params[:position_ids]),
                  task_team_ids: normalized_ids(params[:task_team_ids]),
                  offer_tag_ids: normalized_ids(params[:offer_tag_ids])
                }
              end

              def recipient_count
                return 0 if share_value == Enums::OfferRepositoryShareOption::NONE
                return 0 if share_value == Enums::OfferRepositoryShareOption::NARROW && narrow_criteria_empty?

                resolved_recipient_count
              end

              def resolved_recipient_count
                @resolved_recipient_count ||= OfferRepositoryAccessQuery.recipients_for(
                  offer: offer,
                  share_config: share_config
                ).count
              end

              def title
                return I18n.t("title_none", scope: i18n_scope) if share_value == Enums::OfferRepositoryShareOption::NONE

                title_with_count(recipient_count)
              end

              def scoped_details(include_conditions: false)
                sections = [
                  {
                    heading: I18n.t("scope_heading", scope: i18n_scope),
                    items: scope_status_items(SCOPE_APPLICATION_STATUSES)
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
