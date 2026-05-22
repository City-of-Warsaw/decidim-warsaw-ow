# frozen_string_literal: true

module Decidim
  module Volunteering
    module Shared
      module WhyJoinUs
        class KnowledgeBaseResourcesCell < Decidim::ViewModel

          def show
            cell "decidim/volunteering/shared/why_join_us_card", { counter: resources, counter_text: t("counter_text", scope:), subtext: t("subtext", scope:)}
          end

          def scope
            "decidim.volunteering.content_blocks.why_join_us.knowledge_base"
          end

          def resources
            @resources ||= Decidim::Cms::Navigations::KnowledgeItem.status_active.where(organization: current_organization).count
          end
        end
      end
    end
  end
end
