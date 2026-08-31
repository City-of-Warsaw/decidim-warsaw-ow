# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class UserMessagesController < ApplicationController
        include Decidim::FilterResource
        include Decidim::FilterableResource
        include Decidim::Paginable
        include Decidim::Volunteering::Events::UserMessagesFilterable
        include Decidim::Volunteering::Events::UserMessages::MessagesHelper
        include Decidim::Volunteering::Events::UserEventsNavigationHelper

        helper_method :current_tab, :unread_user_messages_count, :active_count, :archived_count,
                      :message_read_status_class, :message_sender_name, :can_reply_to_message?,
                      :message_scope_display_name, :message_timestamp, :truncated_message_content,
                      :message_scope_with_context, :message_status_icon, :messages_query

        def messages
          redirect_to messages_received_user_events_path
        end

        def received
          enforce_permission_to(:enter_user_events, :event)
          @current_tab = :received
          @messages = collection
          render :index
        end

        def sent
          enforce_permission_to(:enter_user_events, :event)
          @current_tab = :sent
          @messages = collection
          render :index
        end

        def show
          enforce_permission_to(:enter_user_events, :event)
          @message = messages_query.find_message(params[:id])
          @current_tab = params[:tab]&.to_sym || :received

          return redirect_to messages_received_user_events_path unless @message

          # Mark message as read if current user is a recipient
          mark_message_as_read
        end

        def reply
          enforce_permission_to(:enter_user_events, :event)
          @original_message = messages_query.find_message(params[:id])
          @current_tab = params[:tab]&.to_sym || :received

          return redirect_to messages_received_user_events_path unless @original_message

          # Check if reply is allowed
          unless can_reply_to_message?(@original_message)
            flash[:alert] = I18n.t("reply.not_allowed", scope: "decidim.volunteering.events.user_messages")
            redirect_to message_user_events_path(@original_message, tab: @current_tab)
            return
          end

          # Create form for reply
          @form = form(Decidim::Volunteering::Events::UserMessages::ReplyForm).instance
          @form.original_message = @original_message
        end

        def send_reply
          enforce_permission_to(:enter_user_events, :event)
          @original_message = messages_query.find_message(params[:id])
          @current_tab = params[:tab]&.to_sym || :received

          return redirect_to messages_received_user_events_path unless @original_message

          @form = form(Decidim::Volunteering::Events::UserMessages::ReplyForm).from_params(params)
          @form.original_message = @original_message

          Decidim::Volunteering::Events::UserMessages::SendReply.call(@form, @original_message, current_user) do
            on(:ok) do |reply_message|
              flash[:notice] = I18n.t("reply.success", scope: "decidim.volunteering.events.user_messages")
              if reply_message&.persisted?
                redirect_to message_user_events_path(reply_message, tab: :sent)
              else
                # Fallback to sent messages list if reply_message is nil or not persisted
                redirect_to messages_sent_user_events_path
              end
            end

            on(:not_allowed) do
              flash[:alert] = I18n.t("reply.not_allowed", scope: "decidim.volunteering.events.user_messages")
              redirect_to message_user_events_path(@original_message, tab: @current_tab)
            end

            on(:invalid) do
              flash.now[:alert] = I18n.t("reply.error", scope: "decidim.volunteering.events.user_messages")
              render :reply
            end
          end
        end

        private

        def current_tab
          @current_tab || :received
        end

        def base_query
          case current_tab
          when :sent
            messages_query.sent_messages
          else
            messages_query.received_messages
          end
        end

        def collection
          @collection ||= paginate(base_query)
        end

        def messages_query
          @messages_query ||= Decidim::Volunteering::Events::UserMessagesQuery.new(
            current_user: current_user,
            current_organization: current_organization,
            filters: filter_params
          )
        end

        def filter_params
          if params[:q].present?
            params[:q].permit(:search)
          else
            {}
          end
        end

        def mark_message_as_read
          Decidim::Volunteering::Messaging::MessageService.mark_as_read(@message, current_user)
        rescue => e
          Rails.logger.error "Error marking message as read: #{e.message}"
        end


        def find_message
          @message ||= Decidim::Volunteering::Messaging::Message.find(params[:id])
        end

        def mark_as_read_if_recipient
          Decidim::Volunteering::Messaging::MessageService.mark_as_read(@message, current_user)
        rescue => e
          Rails.logger.error "Error marking message as read: #{e.message}"
        end

        # Returns count of unread messages for current user (overrides helper method)
        def unread_user_messages_count
          # Get IDs of events user is registered for
          user_event_ids = event_applications.pluck(:decidim_volunteering_event_id)
          
          # If user has no event applications, return 0
          return 0 if user_event_ids.empty?
          
          @unread_user_messages_count ||= Decidim::Volunteering::Messaging::Message
            .joins(:message_recipients)
            .where(
              organization: current_organization,
              scope: "event",
              scope_id: user_event_ids,
              message_recipients: { 
                decidim_recipient_id: current_user.id,
                read_at: nil 
              }
            )
            .where.not(decidim_sender_id: current_user.id)
            .count
        end
      end
    end
  end
end
