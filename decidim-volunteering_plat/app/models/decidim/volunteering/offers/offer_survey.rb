# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferSurvey < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_surveys"

        include Decidim::Forms::HasQuestionnaire
        include Decidim::Loggable
        include Decidim::Volunteering::Ransackable

        belongs_to :offer,
                   class_name: "Decidim::Volunteering::Offer",
                   foreign_key: "decidim_volunteering_offer_id"
        belongs_to :user,
                   class_name: "Decidim::User",
                   foreign_key: "decidim_user_id"
        belongs_to :organization,
                   class_name: "Decidim::Organization",
                   foreign_key: "decidim_organization_id"

        has_many :offer_survey_positions,
                 class_name: "Decidim::Volunteering::Offers::OfferSurveyPosition",
                 foreign_key: "decidim_volunteering_offer_survey_id",
                 dependent: :destroy

        has_many :positions,
                 through: :offer_survey_positions,
                 source: :position

        has_many :offer_survey_task_teams,
                 class_name: "Decidim::Volunteering::Offers::OfferSurveyTaskTeam",
                 foreign_key: "decidim_volunteering_offer_survey_id",
                 dependent: :destroy

        has_many :task_teams,
                 through: :offer_survey_task_teams,
                 source: :task_team

        has_many :offer_survey_tags,
                 class_name: "Decidim::Volunteering::Offers::OfferSurveyTag",
                 foreign_key: "decidim_volunteering_offer_survey_id",
                 dependent: :destroy

        has_many :offer_tags,
                 through: :offer_survey_tags,
                 source: :offer_tag

        scope :without_positions, -> { where.missing(:positions) }
        scope :assigned_only_to_task_team, lambda { |task_team|
          joins(:task_teams)
            .where(task_teams: { id: task_team.id })
            .group("#{table_name}.id")
            .having("COUNT(DISTINCT task_teams.id) = 1")
        }

        def anonymous?
          metadata["survey_type"] == "anonymous"
        end

        def author_name
          return user.name if user.additional_data&.first_name.blank? && user.additional_data&.last_name.blank?

          "#{user.additional_data.first_name} #{user.additional_data.last_name}"
        end

        def finished?
          finished_at.present?
        end

        def personal?
          metadata["survey_type"] == "personal"
        end

        def for_all_users?
          positions.empty? && task_teams.empty? && offer_tags.empty?
        end

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::Offers::AdminLog::OfferSurveyPresenter
        end

        def presenter
          Decidim::Volunteering::Offers::OfferSurveyPresenter.new(self)
        end

        ransacker :questionnaire_title do
          questionnaires = Decidim::Forms::Questionnaire.arel_table

          Arel::Nodes::InfixOperation.new(
            '->>',
            questionnaires[:title],
            Arel::Nodes.build_quoted(I18n.locale.to_s)
          )
        end
      end
    end
  end
end
