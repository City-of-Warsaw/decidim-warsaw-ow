# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module OfferTargetGroupForm
          extend ActiveSupport::Concern

          included do

            module TargetGroup
              ALL = "all"
              NARROW = "narrow"
            end

            attribute :target_group, String
            validate :validate_target_group_selection

            def target_group_all_checked?
              target_group == TargetGroup::ALL
            end

            def target_group_narrow_checked?
              target_group == TargetGroup::NARROW
            end

            def target_group_options
              [
                [TargetGroup::ALL, I18n.t("target_group.#{TargetGroup::ALL}", scope: target_group_scope)],
                [TargetGroup::NARROW, I18n.t("target_group.#{TargetGroup::NARROW}", scope: target_group_scope)]
              ]
            end

            def validate_target_group_selection
              return unless target_group_narrow_checked?

              if allowed_application_statuses.compact_blank.empty? && position_ids.compact_blank.empty? && task_team_ids.compact_blank.empty? && offer_tag_ids.compact_blank.empty?
                errors.add(:target_group, :position_or_task_team_or_tag_or_status_required)
              end
            end

            def target_group_scope
              raise NotImplementedError
            end
          end
        end
      end
    end
  end
end
