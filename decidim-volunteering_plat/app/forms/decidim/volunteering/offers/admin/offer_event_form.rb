# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferEventForm < Decidim::Form

          include TranslatableAttributes
          include TranslationsHelper
          include OfferTargetGroupForm

          mimic :offer_event

          translatable_attribute :title, String
          translatable_attribute :description, String
          attribute :place, String
          attribute :start_date, Date
          attribute :end_date, Date
          attribute :sign_up_start_date, Date
          attribute :sign_up_end_date, Date
          attribute :start_time, Time
          attribute :end_time, Time
          attribute :has_blocks, Boolean
          attribute :allow_multiple_block_registrations, Boolean
          attribute :total_capacity, Integer
          attribute :position_ids, [Integer]
          attribute :offer_tag_ids, [Integer]
          attribute :task_team_ids, [Integer]
          attribute :allowed_application_statuses, [String]
          attribute :blocks_attributes, [OfferEventBlockForm]

          validates :title, translatable_presence: true
          validates :description, translatable_presence: true
          validates :start_date, :end_date, :sign_up_start_date, :sign_up_end_date, presence: true

          validate :sign_up_period_valid
          validate :event_dates_valid
          validate :event_dates_not_in_past
          validate :blocks_or_time_capacity_present
          validate :blocks_within_event_dates

          # Override valid? to skip validation of blocks_attributes when has_blocks is false
          def valid?(*args)
            # Clear blocks_attributes when has_blocks is false to prevent validation of empty blocks
            self.blocks_attributes = [] if has_blocks == false
            super
          end

          EVENT_MAX_DURATION_IN_DAYS = 2

          def map_model(model)
            super
            self.position_ids = model.offer_event_positions.pluck(:decidim_volunteering_offer_position_id) if model.persisted?
            self.offer_tag_ids = model.offer_event_tags.pluck(:decidim_volunteering_offer_tag_id) if model.persisted?
            self.task_team_ids = model.offer_event_task_teams.pluck(:decidim_volunteering_offer_task_team_id) if model.persisted?
            self.allowed_application_statuses = model.allowed_application_statuses if model.persisted?
            self.blocks_attributes = []

            set_target_group_from_model(model)

            return unless model.persisted?

            if model.has_blocks? && model.user_defined_blocks.any?
              self.blocks_attributes = model.user_defined_blocks.includes(:offer_event_block_registrations).map do |block|
                OfferEventBlockForm.from_model(block).with_context(current_organization: current_organization, current_user: current_user)
              end
            elsif !model.has_blocks? && model.virtual_blocks.any?
              # Extract time and capacity from virtual block
              virtual_block = model.virtual_blocks.first
              self.total_capacity = virtual_block.capacity
            end
          end

          def blocks
            return [] unless has_blocks

            blocks_attributes.reject(&:deleted).sort_by { |block| block.start_at || Time.zone.at(0) }
          end

          def all_blocks_for_form
            # Return all blocks including invalid ones for form rendering
            return [] unless has_blocks

            blocks_attributes.reject { |block| block.deleted }.sort_by { |block| block.start_at || Time.zone.at(0) }
          end

          def blocks_empty?
            blocks_attributes.reject { |block| block.deleted }.empty? && has_blocks
          end

          def target_group_recipients_preview_params
            {
              target_group: target_group.presence || TargetGroup::ALL,
              allowed_application_statuses: Array(allowed_application_statuses).compact_blank,
              position_ids: Array(position_ids).compact_blank,
              task_team_ids: Array(task_team_ids).compact_blank,
              offer_tag_ids: Array(offer_tag_ids).compact_blank
            }
          end

          def recipients_summary_visible?
            target_group_all_checked? || target_group_narrow_checked?
          end

          private

          def sign_up_period_valid
            return unless sign_up_start_date && sign_up_end_date

            return errors.add(:sign_up_end_date, :end_date_before_start_date) if sign_up_end_date < sign_up_start_date

            errors.add(:sign_up_start_date, :start_date_after_event_end_date) if sign_up_start_date > end_date
            errors.add(:sign_up_end_date, :end_date_after_event_end_date) if sign_up_end_date > end_date
          end

          def event_dates_valid
            return unless start_date && end_date

            errors.add(:end_date, :end_date_before_start_date) if end_date < start_date

            # Event can last maximum 2 days
            errors.add(:end_date, :event_duration, count: EVENT_MAX_DURATION_IN_DAYS) if (end_date.to_date - start_date.to_date).to_i > 1
          end

          def blocks_or_time_capacity_present
            if has_blocks
              errors.add(:blocks_attributes, :blank) if blocks.empty?
            else
              errors.add(:start_time, :blank) if start_time.blank?
              errors.add(:end_time, :blank) if end_time.blank?
              errors.add(:total_capacity, :blank) if total_capacity.blank?
              errors.add(:total_capacity, :greater_than, count: 0) if total_capacity && total_capacity <= 0
              
              # Validate that end_time is after start_time
              if start_time.present? && end_time.present?
                start_minutes = time_to_minutes(start_time)
                end_minutes = time_to_minutes(end_time)
                
                if end_minutes <= start_minutes
                  errors.add(:end_time, :must_be_after_start_time)
                end
              end
            end
          end

          def time_to_minutes(time)
            return 0 if time.blank?

            time.hour.minutes + time.min
          end

          def event_dates_not_in_past
            return unless start_date && end_date

            # Only validate for new events or when moving dates to past
            errors.add(:start_date, :start_date_in_past) if start_date < Date.current

            errors.add(:end_date, :end_date_in_past) if end_date < Date.current
          end

          def blocks_within_event_dates
            return unless has_blocks && start_date && end_date

            blocks.each do |block_form|
              next if block_form.deleted
              next unless block_form.start_at && block_form.end_at

              block_start_date = block_form.start_at.to_date
              block_end_date = block_form.end_at.to_date

              if block_start_date < start_date.to_date || block_start_date > end_date.to_date
                errors.add(:blocks_attributes, :block_start_outside_event_dates)
              end

              if block_end_date < start_date.to_date || block_end_date > end_date.to_date
                errors.add(:blocks_attributes, :block_end_outside_event_dates)
              end
            end
          end

          def set_target_group_from_model(model)
            has_narrowed_selection = model.allowed_application_statuses.present? || model.position_ids.present? || model.task_team_ids.present? || model.offer_tag_ids.present?
            self.target_group = has_narrowed_selection ? TargetGroup::NARROW : TargetGroup::ALL
          end

          def target_group_scope = "decidim.volunteering.offers.admin.offer_events"
        end
      end
    end
  end
end
