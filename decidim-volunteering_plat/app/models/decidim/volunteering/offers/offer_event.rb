# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferEvent < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_events"

        include Decidim::Loggable
        include Decidim::TranslatableResource

        belongs_to :offer, class_name: "Decidim::Volunteering::Offer", foreign_key: "decidim_volunteering_offer_id"

        has_many :offer_event_positions, dependent: :destroy, class_name: "Decidim::Volunteering::Offers::OfferEventPosition", foreign_key: "decidim_volunteering_offer_event_id"
        has_many :positions, through: :offer_event_positions, source: :position

        has_many :offer_event_tags, dependent: :destroy, class_name: "Decidim::Volunteering::Offers::OfferEventTag", foreign_key: "decidim_volunteering_offer_event_id"
        has_many :offer_tags, through: :offer_event_tags, source: :offer_tag

        has_many :offer_event_task_teams, dependent: :destroy, class_name: "Decidim::Volunteering::Offers::OfferEventTaskTeam", foreign_key: "decidim_volunteering_offer_event_id"
        has_many :task_teams, through: :offer_event_task_teams, source: :task_team

        # All events can have blocks (either user-defined or virtual)
        has_many :offer_event_blocks, -> { order(start_at: :asc) }, dependent: :destroy, class_name: "Decidim::Volunteering::Offers::OfferEventBlock", foreign_key: "decidim_volunteering_offer_event_id"
        has_many :virtual_blocks, -> { where(virtual_block: true) }, class_name: "Decidim::Volunteering::Offers::OfferEventBlock", foreign_key: "decidim_volunteering_offer_event_id"
        has_many :user_defined_blocks, -> { where(virtual_block: false).order(start_at: :asc) }, class_name: "Decidim::Volunteering::Offers::OfferEventBlock", foreign_key: "decidim_volunteering_offer_event_id"

        # All registrations go through blocks
        has_many :registrations, through: :offer_event_blocks, source: :offer_event_block_registrations

        translatable_fields :title, :description

        validates :offer, presence: true
        validates :sign_up_start_date, :sign_up_end_date, presence: true
        validates :start_date, :end_date, presence: true
        validate :sign_up_period_valid
        validate :event_dates_valid
        validate :application_statuses_valid

        scope :by_offer, ->(offer) { where(offer: offer) }
        scope :open_for_registration, -> { where('sign_up_start_at <= ? AND sign_up_end_at >= ?', Time.current, Time.current) }
        scope :with_blocks_enabled, -> { where(has_blocks: true) }
        scope :with_blocks_disabled, -> { where(has_blocks: false) }
        scope :with_registrations_count, lambda {
          left_joins(offer_event_blocks: :active_registrations)
            .select("decidim_volunteering_offer_events.*,
              COUNT(DISTINCT decidim_volunteering_offer_event_block_registrations.id) AS registrations_count")
            .group("decidim_volunteering_offer_events.id")
        }

        def self.ransackable_attributes(_auth = nil)
          authorizable_ransackable_attributes
        end

        def self.ransackable_associations(_auth = nil)
          authorizable_ransackable_associations
        end

        enum :status, { upcoming: "upcoming", in_progress: "in_progress", finished: "finished" }, prefix: true

        ransacker :registrations_count, type: :integer do
          Arel.sql("registrations_count")
        end

        # List status from requirement 3.3.37. The persisted status column follows
        # the event date range and is updated by a cron job, so the admin list
        # must not filter or sort on that column.
        ransacker :status, type: :string do
          Arel.sql(list_status_sql)
        end

        def self.list_status_sql
          table = connection.quote_table_name(table_name)
          blocks = connection.quote_table_name("decidim_volunteering_offer_event_blocks")
          now = connection.quote(Time.current)
          zone = connection.quote(Time.zone.tzinfo.identifier)
          end_time = <<~SQL.squish
            COALESCE(
              (SELECT MAX(event_blocks.end_at)
               FROM #{blocks} event_blocks
               WHERE event_blocks.decidim_volunteering_offer_event_id = #{table}.id
                 AND event_blocks.end_at IS NOT NULL),
              ((#{table}.end_date + TIME '23:59:59.999999') AT TIME ZONE #{zone})
            )
          SQL

          <<~SQL.squish
            CASE
              WHEN #{end_time} <= #{now} THEN 'finished'
              WHEN #{table}.sign_up_start_date > #{now} THEN 'upcoming'
              ELSE 'in_progress'
            END
          SQL
        end

        ransacker :title, formatter: proc { |v| v.mb_chars.downcase.to_s } do |parent|
          Arel::Nodes::InfixOperation.new('->>',
                                          parent.table[:title], Arel::Nodes.build_quoted('pl'))
        end

        ransacker :description, formatter: proc { |v| v.mb_chars.downcase.to_s } do |parent|
          Arel::Nodes::InfixOperation.new('->>',
                                          parent.table[:description], Arel::Nodes.build_quoted('pl'))
        end

        # Ransack for search by title or description
        ransacker :title_or_description_cont do |parent|
          Arel::Nodes::NamedFunction.new(
            'CONCAT',
            [
              Arel::Nodes::InfixOperation.new('->>', parent.table[:title], Arel::Nodes.build_quoted('pl')),
              Arel::Nodes.build_quoted(' '),
              Arel::Nodes::InfixOperation.new('->>', parent.table[:description], Arel::Nodes.build_quoted('pl'))
            ]
          )
        end

        def blocks_enabled?
          has_blocks?
        end

        def blocks_disabled?
          !has_blocks?
        end

        def virtual_block
          virtual_blocks.first
        end

        def has_virtual_block?
          virtual_blocks.exists?
        end

        def has_user_defined_blocks?
          user_defined_blocks.exists?
        end

        def registration_period_active?
          open_for_registration?
        end

        def total_capacity
          if has_blocks?
            user_defined_blocks.sum(:capacity)
          else
            virtual_blocks.sum(:capacity)
          end
        end

        def total_registrations
          offer_event_blocks.joins(:active_registrations).count
        end

        def available_capacity
          total_capacity - total_registrations
        end

        def capacity_percentage
          return 0 if total_capacity.zero?

          (total_registrations.to_f / total_capacity * 100).round(1)
        end

        def targeted_positions_count
          offer_event_positions.count
        end

        def targeted_tags_count
          offer_event_tags.count
        end

        def targeted_task_teams_count
          offer_event_task_teams.count
        end

        def has_targeting?
          targeted_positions_count > 0 || targeted_tags_count > 0 || targeted_task_teams_count > 0
        end

        def targeted_entities
          {
            positions: positions.to_a,
            tags: offer_tags.to_a,
            task_teams: task_teams.to_a
          }
        end

        def event_start_time
          # Get the earliest start time from all blocks (both user-defined and virtual)
          all_start_times = offer_event_blocks.pluck(:start_at).compact
          return start_date&.beginning_of_day if all_start_times.empty?

          all_start_times.min
        end

        def event_end_time
          # Get the latest end time from all blocks (both user-defined and virtual)
          all_end_times = offer_event_blocks.pluck(:end_at).compact
          return end_date&.end_of_day if all_end_times.empty?

          all_end_times.max
        end

        def event_duration
          start_time = event_start_time
          end_time = event_end_time

          return nil unless start_time && end_time

          ((end_time - start_time) / 1.hour).round(1)
        end

        def open_for_registration?
          return false unless sign_up_start_date && sign_up_end_date

          Time.current >= sign_up_start_date && Time.current <= sign_up_end_date
        end

        def registration_started?
          Time.current >= sign_up_start_date
        end

        def registration_not_started?
          sign_up_start_date && Time.current < sign_up_start_date
        end

        def registration_ended?
          sign_up_end_date && Time.current > sign_up_end_date
        end

        # Get start time from blocks (virtual or user-defined)
        def start_time
          return nil if has_blocks? # For events with blocks, no single start time

          virtual_block&.start_at&.strftime("%H:%M")
        end

        # Get end time from blocks (virtual or user-defined)  
        def end_time
          return nil if has_blocks? # For events with blocks, no single end time

          virtual_block&.end_at&.strftime("%H:%M")
        end

        # Get total capacity from virtual block for non-block events
        def total_capacity_for_display
          return nil if has_blocks?

          virtual_block&.capacity
        end

        ALLOWED_APPLICATION_STATUSES = %w[accepted in_recruitment].freeze

        def allowed_application_statuses
          read_attribute(:allowed_application_statuses) || []
        end

        def allows_application_status?(status)
          return true if allowed_application_statuses.empty? # If no restrictions, allow all

          allowed_application_statuses.include?(status.to_s)
        end

        def eligible_applications
          return offer.applications if allowed_application_statuses.empty?

          offer.applications.where(application_status: allowed_application_statuses)
        end

        def can_user_register?(user)
          return false unless open_for_registration?

          # Individual blocks will check if they specifically have started
          # via block_already_started? in their can_register? method

          # Check if user has eligible application for this offer
          application = offer.applications.find_by(user: user)
          return false unless application

          allows_application_status?(application.application_status)
        end

        # Ensure virtual block is created for events without blocks
        after_create :create_virtual_block_if_needed
        after_update :handle_virtual_block_changes
        after_save :schedule_status_update_job

        # Check if this event allows registration for multiple blocks
        def allows_multiple_block_registrations?
          # Only events with blocks can have multiple registrations
          return false unless has_blocks?

          # If the field is explicitly set to true, allow multiple registrations
          # If nil or false, default to false (no multiple registrations)
          allow_multiple_block_registrations == true
        end

        # Check if user has any registration for this event (regardless of block)
        def user_registered?(user)
          return false unless user

          registrations.joins(:offer_application)
                       .where(decidim_volunteering_offer_applications: { decidim_user_id: user.id })
                       .where(withdrawal_at: nil)
                       .exists?
        end

        # Get user's registered blocks for this event
        def user_registered_blocks(user)
          return OfferEventBlock.none unless user

          offer_event_blocks.joins(offer_event_block_registrations: :offer_application)
                            .where(decidim_volunteering_offer_applications: { decidim_user_id: user.id })
                            .where(decidim_volunteering_offer_event_block_registrations: { withdrawal_at: nil })
        end

        def started?
          event_already_started?
        end

        def finished?
          end_time = event_end_time
          return false unless end_time

          Time.current >= end_time
        end

        # Upcoming before registration opens, in progress from the opening of
        # registration until the event ends, finished once the event has ended.
        # For an event with blocks the end is the latest block end time.
        def list_status
          return "finished" if finished?
          return "upcoming" unless registration_started?

          "in_progress"
        end

        def in_progress?
          started? && !finished?
        end

        private

        def sign_up_period_valid
          return unless sign_up_start_date && sign_up_end_date

          errors.add(:sign_up_end_date, 'must be after or equal to start date') if sign_up_end_date < sign_up_start_date
        end

        def event_dates_valid
          return unless start_date && end_date

          errors.add(:end_date, 'must be after or equal to start date') if end_date < start_date
        end

        def application_statuses_valid
          return if allowed_application_statuses.blank?

          invalid_statuses = allowed_application_statuses - ALLOWED_APPLICATION_STATUSES
          if invalid_statuses.any?
            errors.add(:allowed_application_statuses, "contains invalid statuses: #{invalid_statuses.join(', ')}")
          end
        end

        def create_virtual_block_if_needed
          unless has_blocks?
            unless virtual_blocks.exists?
              create_virtual_block
            end
          end
        end

        def handle_virtual_block_changes
          if has_blocks_changed?
            if has_blocks?
              # Remove virtual blocks when switching to blocks mode
              virtual_blocks.destroy_all
            else
              # Create virtual block when switching to no-blocks mode
              create_virtual_block_if_needed
            end
          end
        end

        def create_virtual_block
          # For new records, get time from form data passed via commands
          # For existing records, use default times
          start_datetime = start_date&.beginning_of_day || Time.current.beginning_of_day
          end_datetime = end_date&.end_of_day || (start_date&.end_of_day || Time.current.end_of_day)

          virtual_blocks.create!(
            virtual_block: true,
            title: title,
            start_at: start_datetime,
            end_at: end_datetime,
            capacity: 50 # Default capacity for virtual blocks
          )
        end

        def schedule_status_update_job
          return unless status_upcoming? && saved_change_to_start_date?

          # Schedule job to run when event should start
          start_time = event_start_time
          return unless start_time && start_time > Time.current

          Decidim::Volunteering::Offers::Admin::OfferEventsStatusUpdateJob.set(wait_until: start_time).perform_later
        end

        def event_already_started?
          start_time = event_start_time
          return false unless start_time

          Time.current >= start_time
        end

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::Offers::AdminLog::OfferEventPresenter
        end
      end
    end
  end
end
