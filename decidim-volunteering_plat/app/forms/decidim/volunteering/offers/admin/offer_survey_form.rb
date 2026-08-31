# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferSurveyForm < Decidim::Form
          include TranslatableAttributes
          include OfferTargetGroupForm

          module SurveyType
            ANONYMOUS = "anonymous"
            PERSONAL = "personal"
          end

          module SurveyPublishStatus
            PUBLISHED = "published"
            UNPUBLISHED = "unpublished"
          end

          translatable_attribute :title, String
          attribute :survey_type, String
          attribute :published, Boolean
          attribute :positions, [Integer]
          attribute :task_teams, [Integer]
          attribute :offer_tag_ids, [Integer]
          attribute :target_group, String
          attribute :questionnaire, OfferSurveyQuestionnaire

          validates :questionnaire, presence: true
          validates :survey_type, presence: true
          validates :target_group, presence: true, if: :target_group_available?
          validates :title, translatable_presence: true

          validate :validate_publish_status_selection
          validate :validate_target_group_selection

          def map_model(model)
            self.title = model.questionnaire.title
            self.positions = model.positions.map(&:id)
            self.survey_type = model.metadata["survey_type"]
            self.task_teams = model.task_teams.map(&:id)
            self.offer_tag_ids = model.offer_tags.map(&:id)
            self.published = model.questionnaire.published_at.present?
            self.questionnaire = OfferSurveyQuestionnaire.from_model(model.questionnaire)
            set_target_group_from_model(model)
          end

          def position_checked?(position)
            positions.include?(position)
          end

          def offer_tag_checked?(offer_tag_id)
            Array(offer_tag_ids).map(&:to_i).include?(offer_tag_id.to_i)
          end

          def target_group_available?
            return false unless context.offer

            context.offer.positions.any? || context.offer.task_teams.any? || context.offer.offer_tags.any?
          end

          def target_group
            value = super

            # Set default to ALL if not set and target group selection is not available
            if value.blank? && !target_group_available?
              Rails.logger.debug("[OFFER_SURVEY_FORM] Auto-setting target_group to ALL (no positions/task_teams/tags)")
              return TargetGroup::ALL
            end

            value
          end

          def publish_options
            [
              [true, I18n.t("survey_publish_option.#{SurveyPublishStatus::PUBLISHED}", scope: "decidim.volunteering.offers.admin.offer_surveys")],
              [false, I18n.t("survey_publish_option.#{SurveyPublishStatus::UNPUBLISHED}", scope: "decidim.volunteering.offers.admin.offer_surveys")]
            ]
          end

          def survey_type_options
            [
              [SurveyType::ANONYMOUS, I18n.t("survey_types.#{SurveyType::ANONYMOUS}", scope: "decidim.volunteering.offers.admin.offer_surveys")],
              [SurveyType::PERSONAL, I18n.t("survey_types.#{SurveyType::PERSONAL}", scope: "decidim.volunteering.offers.admin.offer_surveys")]
            ]
          end

          def task_team_checked?(task_team)
            task_teams.include?(task_team)
          end

          def validate_publish_status_selection
            return unless published.nil?

            errors.add(:published, :required)
          end

          def validate_target_group_selection
            return unless target_group_narrow_checked?

            if positions.compact_blank.empty? && task_teams.compact_blank.empty? && offer_tag_ids.compact_blank.empty?
              errors.add(:target_group, :position_or_task_team_or_tag_required)
            end
          end

          def set_target_group_from_model(model)
            has_narrowed_selection = model.positions.present? || model.task_teams.present? || model.offer_tags.present?
            self.target_group = has_narrowed_selection ? TargetGroup::NARROW : TargetGroup::ALL
          end

          def target_group_recipients_preview_params
            {
              target_group: target_group.presence || TargetGroup::ALL,
              position_ids: Array(positions).compact_blank,
              task_team_ids: Array(task_teams).compact_blank,
              offer_tag_ids: Array(offer_tag_ids).compact_blank
            }
          end

          def recipients_summary_visible?
            target_group_all_checked? || target_group_narrow_checked?
          end

          def target_group_scope = "decidim.volunteering.offers.admin.offer_surveys"
        end
      end
    end
  end
end
