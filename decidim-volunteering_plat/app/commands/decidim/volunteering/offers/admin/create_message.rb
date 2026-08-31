# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Command to create a new message in the admin panel
        class CreateMessage < Decidim::Command
          # Initializes the command.
          #
          # form - Form object containing message data
          # current_user - User creating the message
          # offer - The offer context for the message
          def initialize(form, current_user, offer)
            @form = form
            @current_user = current_user
            @offer = offer
          end

          # Creates the message if valid.
          #
          # Broadcasts :ok if successful, :invalid otherwise.
          def call
            return broadcast(:invalid) unless form.valid?

            recipient_ids = expand_recipient_ids(offer)
            return broadcast(:no_recipients) if recipient_ids.empty?

            @message = create_message_with_service(recipient_ids)

            if @message&.persisted?
              broadcast(:ok, @message)
            else
              broadcast(:invalid)
            end
          rescue StandardError => e
            Rails.logger.error "Error creating message: #{e.message}"
            broadcast(:invalid)
          end

          private

          attr_reader :form, :current_user, :offer, :message

          def create_message_with_service(recipient_ids)
            recipients = Decidim::User.where(id: recipient_ids).to_a
            scope, scope_id = determine_message_scope

            Decidim::Volunteering::Messaging::MessageService.create_and_send(
              sender: current_user,
              recipients: recipients,
              title: form.title,
              content: form.content,
              scope: scope,
              scope_id: scope_id,
              allow_reply: form.allow_reply,
              send_email_notification: form.send_email_notification
            )
          end

          def expand_recipient_ids(offer)
            if form.preselected_recipients?
              expand_legacy_recipient_ids(offer)
            elsif form.people_mode_selected?
              Array(form.volunteer_ids).compact_blank.map(&:to_i).uniq
            elsif form.all_mode_selected?
              MessageRecipientsQuery.user_ids_for(
                offer: offer,
                application_statuses: MessageForm::SEND_TO_ALL_APPLICATION_STATUSES
              )
            elsif form.criteria_mode_selected?
              MessageRecipientsQuery.user_ids_for(
                offer: offer,
                application_statuses: form.application_statuses,
                position_ids: form.position_ids,
                task_team_ids: form.task_team_ids,
                offer_tag_ids: form.offer_tag_ids
              )
            else
              []
            end
          end

          def expand_legacy_recipient_ids(offer)
            expanded_ids = []

            form.recipient_ids.each do |recipient_id|
              if recipient_id.to_s.start_with?("status_")
                status = recipient_id.to_s.sub("status_", "")
                user_ids = offer.applications
                                .where(application_status: status)
                                .pluck(:decidim_user_id)
                expanded_ids.concat(user_ids)
              else
                expanded_ids << recipient_id.to_i
              end
            end

            expanded_ids.uniq
          end

          def determine_message_scope
            if form.scope.present? && form.scope_id.present?
              [form.scope, form.scope_id]
            else
              ["offer", offer.id]
            end
          end
        end
      end
    end
  end
end
