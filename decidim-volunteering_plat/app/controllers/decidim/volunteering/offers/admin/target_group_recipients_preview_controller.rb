# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class TargetGroupRecipientsPreviewController < ApplicationController
          include AdminOffer

          CONTEXT_PERMISSIONS = {
            "repository_share" => { action: :manage, subject: :offer_catalogs_and_files },
            "repository_inherited_share" => { action: :manage, subject: :offer_catalogs_and_files },
            "survey" => { action: :manage, subject: :offer_surveys },
            "offer_event" => { action: :manage, subject: :offer_events }
          }.freeze

          def show
            enforce_context_permission!

            preview = TargetGroupRecipientsPreviewService.call(
              offer:,
              context: params[:context],
              params: preview_params
            )

            render json: preview
          end

          private

          def preview_context
            params.require(:context)
          end

          def preview_params
            params.permit(
              :context,
              :share,
              :target_group,
              :catalog_id,
              position_ids: [],
              task_team_ids: [],
              offer_tag_ids: [],
              allowed_application_statuses: []
            )
          end

          def enforce_context_permission!
            permission = CONTEXT_PERMISSIONS.fetch(preview_context) do
              raise TargetGroupRecipientsPreviewService::UnknownContextError,
                    "Unknown target group recipients preview context: #{preview_context}"
            end

            enforce_permission_to(permission[:action], permission[:subject], offer:)
          end
        end
      end
    end
  end
end
