# frozen_string_literal: true

module Decidim
  module Volunteering
    module Shared
      module WhyJoinUs
        class ActiveOrganizersCell < Decidim::ViewModel

          def show
            cell "decidim/volunteering/shared/why_join_us_card", { counter: organizers, counter_text: t("counter_text", scope:), subtext: t("subtext", scope:) }
          end

          def scope
            "decidim.volunteering.content_blocks.why_join_us.organizers"
          end

          def organizers
            @organizers ||= Decidim::Volunteering::Institutions::Institution
                              .joins(:offers)
                              .where(organization: current_organization)
                              .where.not(status: [Institutions::Enums::InstitutionStatus::NEW, Institutions::Enums::InstitutionStatus::DELETED])
                              .where(offers: { status: :active })
                              .distinct
                              .count
          end
        end
      end
    end
  end
end
