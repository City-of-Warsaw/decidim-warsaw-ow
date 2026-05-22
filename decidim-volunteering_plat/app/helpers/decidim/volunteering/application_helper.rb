module Decidim
  module Volunteering
    module ApplicationHelper

      def language_level_select_options
        @language_options ||= Decidim::VolunteeringPlat::DecidimVolunteeringLanguage
          .all
          .order(weight: :asc)
          .map { |record| [I18n.t(record.language, scope: "languages"), record.id] }
          .sort_by { |row| ActiveSupport::Inflector.transliterate(row.first).downcase }
      end

      def proficiency_level_select_options
        @proficiency_options ||= Decidim::VolunteeringPlat::DecidimVolunteeringLanguageProficiencyLevel
          .all
          .order(weight: :asc)
          .map { |record|
            if record.level.downcase == "native"
              ["#{I18n.t(record.level.downcase, scope: "language_levels")}", record.id]
            else
              ["#{record.level} - #{I18n.t(record.level.downcase, scope: "language_levels")}", record.id]
            end
          }
      end
    end
  end
end
