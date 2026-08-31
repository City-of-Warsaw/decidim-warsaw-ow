# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module TargetGroupRecipientsPreview
          module Strategies
            class InheritedCatalogShare < Base
              STATE_READY = "ready"

              def context
                "repository_inherited_share"
              end

              def context_payload
                {
                  state: STATE_READY
                }
              end

              def description
                return "" if catalog.blank?
                return I18n.t("access_none", scope: i18n_scope) if share_value == Enums::OfferRepositoryShareOption::NONE

                parts = [I18n.t("access", scope: i18n_scope, count: recipient_count)]
                parts.concat(narrow_condition_parts) if share_value == Enums::OfferRepositoryShareOption::NARROW
                parts.join(", ")
              end

              def details
                nil
              end

              private

              def catalog
                return @catalog if defined?(@catalog)

                @catalog = Decidim::Volunteering::Offers::OfferCatalog.find_by(
                  id: params[:catalog_id],
                  decidim_volunteering_offer_id: offer.id
                )
              end

              def share_config
                (catalog&.share || {}).with_indifferent_access
              end

              def share_value
                share_config[:share].presence || Enums::OfferRepositoryShareOption::NONE
              end

              def recipient_count
                return 0 if catalog.blank?
                return 0 if share_value == Enums::OfferRepositoryShareOption::NONE

                OfferRepositoryAccessQuery.recipients_for(offer: offer, share_config: share_config).count
              end

              def title
                return "" if catalog.blank?

                I18n.t("title", scope: i18n_scope, name: catalog.name)
              end

              def narrow_condition_parts
                parts = []

                position_names = names_for_positions(share_config[:position_ids])
                parts << format_dimension(:positions, position_names) if position_names.any?

                task_team_names = names_for_task_teams(share_config[:task_team_ids])
                parts << format_dimension(:task_teams, task_team_names) if task_team_names.any?

                tag_names = names_for_tags(share_config[:offer_tag_ids])
                parts << format_dimension(:tags, tag_names) if tag_names.any?

                parts
              end

              def format_dimension(dimension_key, names)
                "#{I18n.t("dimension.#{dimension_key}", scope: i18n_scope)}: #{join_with_or(names)}"
              end

              def join_with_or(names)
                names.join(" #{I18n.t("join_word", scope: i18n_scope)} ")
              end
            end
          end
        end
      end
    end
  end
end
