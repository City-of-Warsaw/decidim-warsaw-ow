# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Form for document generation configuration
        class DocumentGenerationForm < Decidim::Form
          SELECTION_MODE_CRITERIA = "criteria"
          SELECTION_MODE_PEOPLE = "people"
          STATUS_ACCEPTED = "accepted"
          STATUS_REJECTED = "rejected"

          attribute :template_id, Integer
          attribute :selection_mode, String
          attribute :application_status, String
          attribute :task_team_ids, [Integer]
          attribute :position_ids, [Integer]
          attribute :volunteer_ids, [Integer]
          attribute :expiry_date, Date
          attribute :visible_to_volunteers, Boolean, default: true

          validates :template_id, presence: true
          validate :expiry_date_must_be_in_future, if: -> { expiry_date.present? }
          validate :validate_recipients_selection

          def criteria_mode_selected?
            selection_mode == SELECTION_MODE_CRITERIA
          end

          def people_mode_selected?
            selection_mode == SELECTION_MODE_PEOPLE
          end

          def accepted_status_selected?
            application_status == STATUS_ACCEPTED
          end

          def rejected_status_selected?
            application_status == STATUS_REJECTED
          end

          def position_checked?(position_id)
            Array(position_ids).map(&:to_i).include?(position_id.to_i)
          end

          def task_team_checked?(task_team_id)
            Array(task_team_ids).map(&:to_i).include?(task_team_id.to_i)
          end

          def volunteer_checked?(volunteer_user_id)
            Array(volunteer_ids).map(&:to_i).include?(volunteer_user_id.to_i)
          end

          private

          def validate_recipients_selection
            unless selection_mode.in?([SELECTION_MODE_CRITERIA, SELECTION_MODE_PEOPLE])
              errors.add(:selection_mode, :blank)
              errors.add(:base, I18n.t("document_generation.form.errors.no_recipients",
                                       scope: "decidim.admin.document_generator"))
              return
            end

            if criteria_mode_selected?
              validate_criteria_selection
            else
              validate_people_selection
            end
          end

          def validate_criteria_selection
            return if application_status.in?([STATUS_ACCEPTED, STATUS_REJECTED])

            errors.add(:application_status, :blank)
            errors.add(:base, I18n.t("document_generation.form.errors.select_status",
                                     scope: "decidim.admin.document_generator"))
          end

          def validate_people_selection
            return if Array(volunteer_ids).compact_blank.any?

            errors.add(:base, I18n.t("document_generation.form.errors.no_recipients",
                                     scope: "decidim.admin.document_generator"))
          end

          def expiry_date_must_be_in_future
            return unless expiry_date.present? && expiry_date < Date.current

            errors.add(:expiry_date, I18n.t("document_generation.form.errors.expiry_date_must_be_in_future",
                                            scope: "decidim.admin.document_generator"))
          end
        end
      end
    end
  end
end
