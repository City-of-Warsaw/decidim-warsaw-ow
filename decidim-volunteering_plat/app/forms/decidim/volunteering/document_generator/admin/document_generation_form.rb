# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Form for document generation configuration
        class DocumentGenerationForm < Decidim::Form
          attribute :template_id, Integer

          # Group selections (checkboxes instead of radio buttons)
          attribute :task_team_ids, [Integer]
          attribute :position_ids, [Integer]
          attribute :volunteer_ids, [Integer]
          attribute :recipients, String

          # New fields
          attribute :expiry_date, Date
          attribute :visible_to_volunteers, Boolean, default: true

          validates :template_id, presence: true
          validate :expiry_date_must_be_in_future, if: -> { expiry_date.present? }
          validate :at_least_one_recipient_selected

          def map_model(_model)
            # This form doesn't map to a model
          end

          def recipients_selected?
            all_accepted_option_selected? ||
              all_rejected_option_selected? ||
              (task_team_ids.present? && task_team_ids.any?) ||
              (position_ids.present? && position_ids.any?) ||
              (volunteer_ids.present? && volunteer_ids.any?)
          end

          def all_accepted_option_selected?
            recipients == "all_accepted"
          end

          def all_rejected_option_selected?
            recipients == "all_rejected"
          end

          def positions_option_selected?
            recipients == "positions"
          end

          def task_teams_option_selected?
            recipients == "task_teams"
          end

          def volunteers_option_selected?
            recipients == "volunteers"
          end

          private

          def at_least_one_recipient_selected
            return if recipients_selected?

            errors.add(:base, I18n.t("document_generation.form.errors.no_recipients",
                                     scope: "decidim.admin.document_generator"))
          end

          def recipient_options
            @recipient_options ||= [
              { key: "all_accepted", label: I18n.t("document_generation.form.options.all_accepted",) },
              { key: "all_rejected", label: I18n.t("document_generation.form.options.all_rejected",) },
              { key: "task_team", label: I18n.t("document_generation.form.options.task_team_ids",) },
              { key: "positions", label: I18n.t("document_generation.form.options.position_ids",) },
              { key: "volunteers", label: I18n.t("document_generation.form.options.volunteer_ids",) },
              { key: "visible_to_volunteers", label: I18n.t("document_generation.form.options.visible_to_volunteers",) },
            ]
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
