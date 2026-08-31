# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Form object for creating and editing messages in admin panel
        class MessageForm < Decidim::Form
          mimic :message

          SELECTION_MODE_ALL = "all"
          SELECTION_MODE_CRITERIA = "criteria"
          SELECTION_MODE_PEOPLE = "people"
          SELECTION_MODES = [SELECTION_MODE_ALL, SELECTION_MODE_CRITERIA, SELECTION_MODE_PEOPLE].freeze
          SEND_TO_ALL_APPLICATION_STATUSES = %w[
            awaiting
            in_recruitment
            accepted
          ].freeze
          SELECTABLE_APPLICATION_STATUSES = %w[
            awaiting
            in_recruitment
            accepted
            rejected
            resignation
          ].freeze

          attribute :title, String
          attribute :content, String
          attribute :recipient_ids, Array[String]
          attribute :selection_mode, String
          attribute :application_statuses, Array[String]
          attribute :position_ids, Array[Integer]
          attribute :task_team_ids, Array[Integer]
          attribute :offer_tag_ids, Array[Integer]
          attribute :volunteer_ids, Array[Integer]
          attribute :allow_reply, Boolean, default: true
          attribute :send_email_notification, Boolean, default: true
          attribute :return_to, String
          attribute :tab, String
          attribute :scope, String
          attribute :scope_id, Integer

          validates :title, presence: true, length: { maximum: 500 }
          validates :content, presence: true, length: { maximum: 5000 }
          validate :validate_recipients_selection
          validate :validate_recipients_exist

          def map_model(model)
            self.title = model.title
            self.content = model.content
            self.allow_reply = model.allow_reply
            self.send_email_notification = model.send_email_notification
            self.scope = model.scope if model.respond_to?(:scope)
            self.scope_id = model.scope_id if model.respond_to?(:scope_id)
          end

          def all_mode_selected?
            selection_mode == SELECTION_MODE_ALL
          end

          def criteria_mode_selected?
            selection_mode == SELECTION_MODE_CRITERIA
          end

          def people_mode_selected?
            selection_mode == SELECTION_MODE_PEOPLE || (selection_mode.blank? && preselected_recipients?)
          end

          def preselected_recipients?
            Array(recipient_ids).compact_blank.any?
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

          def application_status_checked?(status)
            Array(application_statuses).map(&:to_s).include?(status.to_s)
          end

          def volunteer_checked?(volunteer_user_id)
            Array(volunteer_ids).map(&:to_i).include?(volunteer_user_id.to_i)
          end

          private

          def validate_recipients_selection
            if preselected_recipients?
              self.recipient_ids = recipient_ids.reject(&:blank?)
              return
            end

            unless selection_mode.in?(SELECTION_MODES)
              errors.add(:selection_mode, :blank)
              errors.add(:recipient_ids, I18n.t("messages.form.errors.selection_mode_required",
                                                scope: "decidim.volunteering.offers.admin"))
              return
            end

            validate_people_selection if people_mode_selected?
            validate_criteria_selection if criteria_mode_selected?
          end

          def validate_criteria_selection
            return if criteria_filters_present?

            errors.add(:recipient_ids, I18n.t("messages.form.errors.criteria_required",
                                               scope: "decidim.volunteering.offers.admin"))
          end

          def criteria_filters_present?
            Array(application_statuses).compact_blank.any? ||
              Array(position_ids).compact_blank.any? ||
              Array(task_team_ids).compact_blank.any? ||
              Array(offer_tag_ids).compact_blank.any?
          end

          def validate_people_selection
            return if Array(volunteer_ids).compact_blank.any?

            errors.add(:volunteer_ids, I18n.t("messages.form.errors.recipients_required",
                                              scope: "decidim.volunteering.offers.admin"))
            errors.add(:recipient_ids, I18n.t("messages.form.errors.recipients_required",
                                              scope: "decidim.volunteering.offers.admin"))
          end

          def validate_recipients_exist
            return unless preselected_recipients?

            recipient_ids.each do |id|
              next if id.to_s.start_with?("status_")

              id_int = id.to_i
              next if id_int.positive? && Decidim::User.exists?(id: id_int)

              errors.add(:recipient_ids, I18n.t("messages.form.errors.invalid_recipient",
                                                scope: "decidim.volunteering.offers.admin"))
              break
            end
          end
        end
      end
    end
  end
end
