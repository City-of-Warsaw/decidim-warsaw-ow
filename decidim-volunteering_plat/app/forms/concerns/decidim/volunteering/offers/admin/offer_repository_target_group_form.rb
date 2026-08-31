# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module OfferRepositoryTargetGroupForm
          extend ActiveSupport::Concern

          included do
            attribute :share, String
            attribute :position_ids, [Integer]
            attribute :task_team_ids, [Integer]
            attribute :offer_tag_ids, [Integer]

            validate :validate_narrow_share_selection

            def share_none_checked?
              share == Enums::OfferRepositoryShareOption::NONE
            end

            def share_all_checked?
              share == Enums::OfferRepositoryShareOption::ALL
            end

            def share_narrow_checked?
              share == Enums::OfferRepositoryShareOption::NARROW
            end

            def recipients_summary_visible?
              share.present?
            end

            def narrow_criteria_available?
              offer_record = context&.offer
              return false unless offer_record

              offer_record.positions.any? || offer_record.task_teams.any? || offer_record.offer_tags.any?
            end

            def position_checked?(position_id)
              Array(position_ids).map(&:to_i).include?(position_id.to_i)
            end

            def task_team_checked?(task_team_id)
              Array(task_team_ids).map(&:to_i).include?(task_team_id.to_i)
            end

            def offer_tag_checked?(offer_tag_id)
              Array(offer_tag_ids).map(&:to_i).include?(offer_tag_id.to_i)
            end

            def share_options
              Enums::OfferRepositoryShareOption.options.map do |option|
                [I18n.t("decidim.volunteering.admin.files.share_options.#{option}"), option]
              end
            end

            def default_share_value
              narrow_criteria_available? ? Enums::OfferRepositoryShareOption::NONE : Enums::OfferRepositoryShareOption::ALL
            end

            def map_share_from_model(model)
              share_data = model.share.with_indifferent_access
              self.share = share_data[:share].presence || default_share_value
              self.position_ids = Array(share_data[:position_ids]).compact_blank
              self.task_team_ids = Array(share_data[:task_team_ids]).compact_blank
              self.offer_tag_ids = Array(share_data[:offer_tag_ids]).compact_blank
            end

            def share_data_attributes
              {
                share: resolved_share_value,
                position_ids: narrow_share_attributes? ? position_ids.compact_blank : [],
                task_team_ids: narrow_share_attributes? ? task_team_ids.compact_blank : [],
                offer_tag_ids: narrow_share_attributes? ? offer_tag_ids.compact_blank : []
              }
            end

            private

            def resolved_share_value
              return Enums::OfferRepositoryShareOption::ALL if share.blank? && !narrow_criteria_available?

              share
            end

            def narrow_share_attributes?
              share == Enums::OfferRepositoryShareOption::NARROW
            end

            def validate_narrow_share_selection
              return unless share_narrow_checked?

              if position_ids.compact_blank.empty? && task_team_ids.compact_blank.empty? && offer_tag_ids.compact_blank.empty?
                errors.add(:share, :position_or_task_team_or_tag_required)
              end
            end
          end
        end
      end
    end
  end
end
