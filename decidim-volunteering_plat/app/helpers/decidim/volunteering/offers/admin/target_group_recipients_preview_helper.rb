# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module TargetGroupRecipientsPreviewHelper
          REPOSITORY_SHARE_CONTEXT = "repository_share"
          INHERITED_CATALOG_SHARE_CONTEXT = "repository_inherited_share"
          SURVEY_CONTEXT = "survey"
          OFFER_EVENT_CONTEXT = "offer_event"

          def target_group_recipients_preview_path(offer, context:, **query_params)
            decidim_admin_volunteering_offers.offer_target_group_recipients_preview_path(
              offer_id: offer.id,
              context: context,
              **query_params
            )
          end

          def target_group_recipients_preview_for(form_object, offer:, context:)
            TargetGroupRecipientsPreviewService.call(
              offer: offer,
              context: context,
              params: target_group_recipients_preview_form_params(form_object, context: context)
            )
          end

          def inherited_catalog_share_preview_for(offer:, catalog_id:)
            TargetGroupRecipientsPreviewService.call(
              offer: offer,
              context: INHERITED_CATALOG_SHARE_CONTEXT,
              params: { catalog_id: catalog_id }
            )
          end

          def inherited_catalog_share_select_options(offer)
            Decidim::Volunteering::Offers::OfferCatalog.where(decidim_volunteering_offer_id: offer.id).map do |catalog|
              preview = inherited_catalog_share_preview_for(offer: offer, catalog_id: catalog.id)

              [
                catalog.name,
                catalog.id,
                {
                  "data-inherited-title" => preview[:title],
                  "data-inherited-description" => preview[:description],
                  "data-inherited-state" => preview[:state]
                }
              ]
            end
          end

          private

          def target_group_recipients_preview_form_params(form_object, context:)
            case context
            when REPOSITORY_SHARE_CONTEXT
              form_object.share_data_attributes
            when SURVEY_CONTEXT, OFFER_EVENT_CONTEXT
              form_object.target_group_recipients_preview_params
            else
              {}
            end
          end
        end
      end
    end
  end
end
