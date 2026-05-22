# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpdateOfferEvent < Decidim::Command
          def initialize(form, offer_event, user)
            @form = form
            @offer_event = offer_event
            @user = user
          end

          def call
            return broadcast(:invalid) if form.invalid?

            # Store original values for change detection
            @original_event_data = capture_event_changes
            @original_blocks_data = capture_blocks_changes

            begin
              transaction do
                update_offer_event
                update_blocks
                update_targeting_associations

                # Send notifications for changes
                # DISABLED: Email notifications about event and block changes
                # notify_event_changes if has_significant_event_changes?
                # notify_block_changes if has_significant_block_changes?
              end

              broadcast(:ok, offer_event)
            rescue StandardError => e
              Rails.logger.error "[UpdateOfferEvent] Exception: #{e.class.name} - #{e.message}"
              broadcast(:invalid)
            end
          end

          private

          attr_reader :form, :offer_event, :user

          def update_offer_event
            Decidim.traceability.perform_action!(:update, offer_event, user, extra_log_attributes) do
              allowed_application_statuses = form.target_group_narrow_checked? ? form.allowed_application_statuses : []
              offer_event.update!(
                title: form.title,
                description: form.description,
                place: form.place,
                start_date: form.start_date,
                end_date: form.end_date,
                sign_up_start_date: form.sign_up_start_date&.beginning_of_day,
                sign_up_end_date: form.sign_up_end_date&.end_of_day,
                has_blocks: form.has_blocks,
                allow_multiple_block_registrations: form.allow_multiple_block_registrations,
                allowed_application_statuses: allowed_application_statuses.compact_blank,
                status: offer_event.status
              )
            end
          end

          def update_blocks
            if form.has_blocks
              update_user_defined_blocks
              offer_event.virtual_blocks.destroy_all
            else
              update_virtual_block
              offer_event.user_defined_blocks.destroy_all
            end
          end

          def update_user_defined_blocks
            # Remove blocks marked for destruction
            blocks_to_destroy = form.blocks_attributes.select { |block| block.deleted && block.id.present? }

            blocks_to_destroy.each do |block_form|
              block = offer_event.offer_event_blocks.find(block_form.id)
              notify_volunteers_of_block_deletion(block)
              block.destroy!
            end

            # Update or create blocks
            form.blocks.each do |block_form|
              if block_form.id.present?
                block = offer_event.offer_event_blocks.find(block_form.id)
                original_block_data = @original_blocks_data[block.id]

                # Check for significant changes
                if original_block_data && has_significant_block_changes_for(block_form, original_block_data)
                  # Notify users before updating
                  # DISABLED: Email notifications about block changes
                  # notify_volunteers_of_block_update(block, block_form, original_block_data)
                  @block_changes_detected = true
                end

                block.update!(
                  title: block_form.title,
                  start_at: block_form.start_at,
                  end_at: block_form.end_at,
                  capacity: block_form.capacity
                )
              else
                offer_event.offer_event_blocks.create!(
                  title: block_form.title,
                  start_at: block_form.start_at,
                  end_at: block_form.end_at,
                  capacity: block_form.capacity,
                  virtual_block: false
                )
              end
            end
          end

          def update_virtual_block
            virtual_block = offer_event.virtual_blocks.first

            # If form values are present, use them; otherwise preserve existing virtual block values or use reasonable defaults
            start_datetime = if form.start_time.present?
                               combine_date_time(form.start_date, form.start_time)
                             elsif virtual_block&.start_at
                               # Preserve existing time from virtual block, but update the date
                               existing_time = virtual_block.start_at.strftime("%H:%M")
                               combine_date_time(form.start_date, existing_time)
                             else
                               # Default to event start date at beginning of day only for new blocks
                               form.start_date&.beginning_of_day || Time.current.beginning_of_day
                             end

            end_datetime = if form.end_time.present?
                             combine_date_time(form.end_date, form.end_time)
                           elsif virtual_block&.end_at
                             # Preserve existing time from virtual block, but update the date
                             existing_time = virtual_block.end_at.strftime("%H:%M")
                             combine_date_time(form.end_date, existing_time)
                           else
                             # Default to event end date at end of day only for new blocks
                             form.end_date&.end_of_day || (form.start_date&.end_of_day || Time.current.end_of_day)
                           end

            capacity = if form.total_capacity.present?
                         form.total_capacity
                       elsif virtual_block&.capacity
                         # Preserve existing capacity
                         virtual_block.capacity
                       else
                         # Default capacity only for new blocks
                         50
                       end

            Rails.logger.debug "Calculated values - start_datetime: #{start_datetime}, end_datetime: #{end_datetime}, capacity: #{capacity}"

            if virtual_block
              virtual_block.update!(
                title: form.title,
                start_at: start_datetime,
                end_at: end_datetime,
                capacity: capacity
              )
            else
              offer_event.offer_event_blocks.create!(
                title: form.title,
                start_at: start_datetime,
                end_at: end_datetime,
                capacity: capacity,
                virtual_block: true
              )
            end
          end

          def update_targeting_associations
            # Update position associations
            offer_event.offer_event_positions.destroy_all
            position_ids = form.target_group_narrow_checked? ? form.position_ids : []
            position_ids.compact_blank.each do |position_id|
              offer_event.offer_event_positions.create!(
                decidim_volunteering_offer_position_id: position_id
              )
            end

            # Update tag associations
            offer_event.offer_event_tags.destroy_all
            offer_tag_ids = form.target_group_narrow_checked? ? form.offer_tag_ids : []
            offer_tag_ids.compact_blank.each do |tag_id|
              offer_event.offer_event_tags.create!(
                decidim_volunteering_offer_tag_id: tag_id
              )
            end

            # Update task team associations
            offer_event.offer_event_task_teams.destroy_all
            task_team_ids = form.target_group_narrow_checked? ? form.task_team_ids : []
            task_team_ids.compact_blank.each do |task_team_id|
              offer_event.offer_event_task_teams.create!(
                decidim_volunteering_offer_task_team_id: task_team_id
              )
            end
          end

          def combine_date_time(date, time)
            return date.beginning_of_day if time.blank?

            date.beginning_of_day + time.hour.hours + time.min.minutes
          end

          def notify_volunteers_of_block_deletion(block)
            # Find all registered volunteers for this block
            registered_users = block.offer_event_block_registrations
                                    .joins(:offer_application)
                                    .where(decidim_volunteering_offer_applications: {
                                      application_status: ['accepted', 'in_recruitment']
                                    })
                                    .includes(offer_application: :user)
                                    .map(&:offer_application)
                                    .map(&:user)
                                    .uniq

            return if registered_users.empty?

            # Prepare block data for the email (since block will be deleted)
            block_data = {
              title: block.title,
              start_at: block.start_at,
              end_at: block.end_at,
              offer_event_title: block.offer_event.title
            }

            # Send notification emails immediately (not async) since block will be deleted
            registered_users.each do |user|
              Decidim::Volunteering::Offers::Admin::OfferEventDeleteMailer
                .notify_block_deletion_with_data(user, block.offer_event.offer, block.offer_event, block_data)
                .deliver_now
            end

            # Send in-app notifications for block deletion
            # Use the parent offer as resource to avoid cascade deletion when offer_event is updated
            # Pass the event title via extra since we're using offer as resource
            # NOTE: Email sending is disabled in DeleteEventEvent class (email_subject returns false)
            # because we send a dedicated email via OfferEventDeleteMailer
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.events.event_deleted",
              event_class: Decidim::Volunteering::Events::Admin::Events::DeleteEventEvent,
              resource: block.offer_event.offer,
              affected_users: registered_users,
              extra: {
                deleted_event_title: block.offer_event.title
              }
            )
          end

          def capture_event_changes
            {
              title: offer_event.title,
              description: offer_event.description,
              place: offer_event.place,
              start_date: offer_event.start_date,
              end_date: offer_event.end_date,
              sign_up_start_date: offer_event.sign_up_start_date,
              sign_up_end_date: offer_event.sign_up_end_date
            }
          end

          def capture_blocks_changes
            # Capture existing blocks data for comparison
            existing_blocks = {}
            offer_event.offer_event_blocks.each do |block|
              existing_blocks[block.id] = {
                title: block.title,
                start_at: block.start_at,
                end_at: block.end_at,
                capacity: block.capacity
              }
            end
            existing_blocks
          end

          def has_significant_event_changes?
            return false unless @original_event_data

            significant_fields = [:title, :description, :start_date, :end_date, :sign_up_start_date, :sign_up_end_date]

            significant_fields.any? do |field|
              @original_event_data[field] != offer_event.send(field)
            end
          end

          def has_significant_block_changes?
            return false unless @original_blocks_data

            # For events with blocks, @block_changes_detected is already set correctly
            # in notify_volunteers_of_block_update which checks registrations per block

            @block_changes_detected ||= false
            @block_changes_detected
          end

          def notify_event_changes
            # Get all registered users for this event
            registered_users = get_event_registered_users

            # Prepare changes summary
            changes = build_event_changes_summary

            # Send notifications
            registered_users.each do |user|
              Decidim::Volunteering::Offers::Admin::OfferEventUpdateMailer
                .notify_event_update(user, offer_event.offer, offer_event, changes)
                .deliver_later
            end
          end

          def notify_block_changes
            # Notifications for block changes will be sent per block in update_user_defined_blocks
            # This method is kept for consistency and future enhancements
          end

          def get_event_registered_users
            # Get all users registered to any blocks in this event
            Decidim::User.joins(
              applications: {
                offer_event_block_registrations: :offer_event_block
              }
            ).where(
              decidim_volunteering_offer_event_blocks: {
                decidim_volunteering_offer_event_id: offer_event.id
              },
              decidim_volunteering_offer_event_block_registrations: {
                withdrawal_at: nil
              },
              decidim_volunteering_offer_applications: {
                application_status: ['accepted', 'in_recruitment']
              }
            ).distinct
          end

          def build_event_changes_summary
            changes = {}

            if @original_event_data[:title] != offer_event.title
              changes[:title] = { from: @original_event_data[:title], to: offer_event.title }
            end

            if @original_event_data[:description] != offer_event.description
              changes[:description] = { from: @original_event_data[:description], to: offer_event.description }
            end

            if @original_event_data[:place] != offer_event.place
              changes[:place] = { from: @original_event_data[:place], to: offer_event.place }
            end

            if @original_event_data[:start_date] != offer_event.start_date
              changes[:start_date] = { from: @original_event_data[:start_date], to: offer_event.start_date }
            end

            if @original_event_data[:end_date] != offer_event.end_date
              changes[:end_date] = { from: @original_event_data[:end_date], to: offer_event.end_date }
            end

            if @original_event_data[:sign_up_start_date] != offer_event.sign_up_start_date
              changes[:sign_up_start_date] = { from: @original_event_data[:sign_up_start_date], to: offer_event.sign_up_start_date }
            end

            if @original_event_data[:sign_up_end_date] != offer_event.sign_up_end_date
              changes[:sign_up_end_date] = { from: @original_event_data[:sign_up_end_date], to: offer_event.sign_up_end_date }
            end

            changes
          end

          def has_significant_block_changes_for(block_form, original_data)
            return false unless original_data

            # Check for changes in time-related fields (title and capacity don't matter for notification)
            original_data[:start_at] != block_form.start_at ||
              original_data[:end_at] != block_form.end_at
          end

          def notify_volunteers_of_block_update(block, new_block_form, original_data)
            # Find all registered volunteers for this specific block
            registered_users = block.offer_event_block_registrations
                                    .joins(:offer_application)
                                    .where(decidim_volunteering_offer_applications: {
                                      application_status: ['accepted', 'in_recruitment']
                                    })
                                    .where(withdrawal_at: nil)
                                    .includes(offer_application: :user)
                                    .map(&:offer_application)
                                    .map(&:user)
                                    .uniq

            return if registered_users.empty?

            # Prepare changes summary
            changes = build_block_changes_summary(new_block_form, original_data)

            # Send notification emails
            registered_users.each do |user|
              Decidim::Volunteering::Offers::Admin::OfferEventUpdateMailer
                .notify_block_update(user, block.offer_event.offer, block.offer_event, changes)
                .deliver_later
            end
          end

          def build_block_changes_summary(new_block_form, original_data)
            changes = {}

            if original_data[:title] != new_block_form.title
              changes[:title] = { from: original_data[:title], to: new_block_form.title }
            end

            if original_data[:start_at] != new_block_form.start_at
              changes[:start_at] = { from: original_data[:start_at], to: new_block_form.start_at }
            end

            if original_data[:end_at] != new_block_form.end_at
              changes[:end_at] = { from: original_data[:end_at], to: new_block_form.end_at }
            end

            if original_data[:capacity] != new_block_form.capacity
              changes[:capacity] = { from: original_data[:capacity], to: new_block_form.capacity }
            end

            changes
          end

          def has_registered_volunteers_for_event?
            # Check if there are any registered volunteers for this event (for virtual blocks)
            Decidim::Volunteering::Offers::OfferApplication
              .joins(:offer_event_block_registrations)
              .where(
                decidim_volunteering_offer_event_block_registrations: {
                  offer_event_block: offer_event.offer_event_blocks,
                  withdrawal_at: nil
                },
                application_status: ['accepted', 'in_recruitment']
              )
              .exists?
          end

          def extra_log_attributes
            {
              offer: {
                id: offer_event.offer.id,
                title: offer_event.offer.title
              }
            }
          end
        end
      end
    end
  end
end
