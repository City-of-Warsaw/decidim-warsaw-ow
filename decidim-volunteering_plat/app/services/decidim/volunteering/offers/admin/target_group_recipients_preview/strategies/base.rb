# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module TargetGroupRecipientsPreview
          module Strategies
            class Base
              I18N_SCOPE = "decidim.volunteering.offers.admin.target_group_recipients_preview"
              APPLICATION_STATUS_I18N_SCOPE = "decidim.volunteering.offers.user_applications.statuses"
              STATE_READY = "ready"
              STATE_EMPTY = "empty"

              def self.call(offer:, params:)
                new(offer:, params:).call
              end

              def initialize(offer:, params:)
                @offer = offer
                @params = params
              end

              def call
                {
                  context:,
                  count: recipient_count,
                  title:,
                  description:,
                  details:
                }.merge(context_payload)
              end

              private

              attr_reader :offer, :params

              def context
                raise NotImplementedError
              end

              def context_payload
                {}
              end

              def recipient_count
                raise NotImplementedError
              end

              def title
                raise NotImplementedError
              end

              def description
                raise NotImplementedError
              end

              def details
                nil
              end

              def i18n_scope
                "#{I18N_SCOPE}.#{context}"
              end

              def title_with_count(count)
                return I18n.t("title_none", scope: i18n_scope) if count.to_i.zero?

                I18n.t("title", scope: i18n_scope, count: count)
              end

              def empty_or_ready_state(count)
                count.to_i.zero? ? STATE_EMPTY : STATE_READY
              end

              def join_with_comma(names)
                names.join(", ")
              end

              def format_dimension(dimension_key, names)
                "#{I18n.t("dimension.#{dimension_key}", scope: i18n_scope)}: #{join_with_comma(names)}"
              end

              def build_details(sections:, footer: nil)
                {
                  sections: sections,
                  footer: footer
                }
              end

              def scope_status_items(statuses)
                Array(statuses).map do |status|
                  I18n.t(
                    "scope_status_item",
                    scope: i18n_scope,
                    status: translated_application_status(status)
                  )
                end
              end

              def translated_application_status(status)
                I18n.t(status, scope: APPLICATION_STATUS_I18N_SCOPE)
              end

              def names_for_positions(position_ids)
                normalized_ids(position_ids).filter_map do |id|
                  position = Decidim::Volunteering::Position.find_by(id:)
                  translated_attribute(position&.title)
                end.compact_blank
              end

              def names_for_task_teams(task_team_ids)
                normalized_ids(task_team_ids).filter_map do |id|
                  Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id:)&.name
                end.compact_blank
              end

              def names_for_tags(tag_ids)
                normalized_ids(tag_ids).filter_map do |id|
                  Decidim::Volunteering::Offers::OfferTag.find_by(id:)&.name
                end.compact_blank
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
  end
end
