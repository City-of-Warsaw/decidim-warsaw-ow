# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class CreateOfferEvent < Decidim::Command
          def initialize(form, offer, user)
            @form = form
            @offer = offer
            @user = user
          end

          def call
            unless form.valid?
              return broadcast(:invalid)
            end

            transaction do
              create_offer_event
              create_blocks if form.has_blocks
              create_virtual_block_with_form_data(form.start_time, form.end_time, form.total_capacity) unless form.has_blocks
              create_targeting_associations
            end

            notify_eligible_volunteers

            broadcast(:ok, offer_event)
          end

          private

          attr_reader :form, :offer, :user, :offer_event

          def create_offer_event
            Rails.logger.debug "Form title: #{form.title.inspect}"
            Rails.logger.debug "Form description: #{form.description.inspect}"
            allowed_application_statuses = form.target_group_narrow_checked? ? form.allowed_application_statuses : []

            Decidim.traceability.perform_action!(:create, Decidim::Volunteering::Offers::OfferEvent, form.current_user, extra_log_attributes) do
              @offer_event = offer.offer_events.create!(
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
                status: "upcoming"
              )
            end
          end

          def create_blocks
            Rails.logger.debug "=== Creating blocks ==="
            Rails.logger.debug "Number of blocks to create: #{form.blocks.count}"

            form.blocks.each_with_index do |block_form, index|

              begin
                block = offer_event.offer_event_blocks.create!(
                  title: block_form.title,
                  start_at: block_form.start_at,
                  end_at: block_form.end_at,
                  capacity: block_form.capacity,
                  virtual_block: false
                )
                Rails.logger.debug "Block #{index} created successfully with ID: #{block.id}"
              rescue => e
                Rails.logger.error "Failed to create block #{index}: #{e.message}"
                Rails.logger.error "Block validation errors: #{e.record.errors.full_messages}" if e.respond_to?(:record)
                raise e
              end
            end
          end

          def create_virtual_block_with_form_data(start_time, end_time, total_capacity)
            virtual_block = @offer_event.virtual_blocks.first

            return unless virtual_block

            if start_time.present? && end_time.present? && total_capacity.present?
              start_datetime = combine_date_time(@offer_event.start_date, start_time)
              end_datetime = combine_date_time(@offer_event.end_date, end_time)
              capacity = total_capacity.to_i

              virtual_block.update!(
                start_at: start_datetime,
                end_at: end_datetime,
                capacity: capacity
              )
            end
          end

          def create_targeting_associations
            # Create position associations
            position_ids = form.target_group_narrow_checked? ? form.position_ids : []
            position_ids.compact_blank.each do |position_id|
              offer_event.offer_event_positions.create!(
                decidim_volunteering_offer_position_id: position_id
              )
            end

            # Create tag associations
            offer_tag_ids = form.target_group_narrow_checked? ? form.offer_tag_ids : []
            offer_tag_ids.compact_blank.each do |tag_id|
              offer_event.offer_event_tags.create!(
                decidim_volunteering_offer_tag_id: tag_id
              )
            end

            # Create task team associations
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

          def notify_eligible_volunteers
            # Publish notification event to eligible volunteers based on event targeting
            # Use offer as resource to avoid cascade deletion if offer_event is deleted
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.events.new_offer_event",
              event_class: Decidim::Volunteering::Events::Admin::Events::NewOfferEventEvent,
              resource: offer,
              affected_users: eligible_volunteers,
              extra: {
                offer_id: offer.id,
                offer_event_id: offer_event.id,
                offer_event_title: offer_event.title,
                offer_title: offer.title
              }
            )
          end

          def eligible_volunteers
            Decidim::Volunteering::Offers::Admin::OfferEventRecipientsQuery.for(offer_event)
          end

          def extra_log_attributes
            {
              offer: {
                id: offer.id,
                title: offer.title
              },
            }
          end
        end
      end
    end
  end
end
