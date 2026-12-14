# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class MessagesController < ApplicationController
          include Decidim::FilterResource
          include Decidim::FilterableResource
          include Decidim::Admin::Filterable
          include Decidim::Paginable
          include Decidim::Volunteering::Events::Admin::MessagesFilterable
          include Decidim::Volunteering::Events::Admin::MessagesHelper

          before_action :set_breadcrumb_item

          layout "decidim/admin/events"

          helper_method :current_tab, :event

          add_breadcrumb_item_from_menu :admin_events_menu, except: [:index, :new, :create]

          def index
            enforce_permission_to(:enter, :volunteering_events, event: event)
            # For global messages, show all messages from all events
            if params[:event_id].blank?
              redirect_to received_messages_path
            else
              redirect_to received_event_event_messages_path(event)
            end
          end

          def received
            enforce_permission_to(:enter, :volunteering_events, event: event)
            @current_tab = :received
            @messages = collection
            render :index
          end

          def sent
            enforce_permission_to(:enter, :volunteering_events, event: event)
            @current_tab = :sent
            @messages = collection
            render :index
          end

          def show
            enforce_permission_to(:enter, :volunteering_events, event: event)
            @message = find_message
            @current_tab = params[:tab]&.to_sym || :received

            # Mark message as read if current user is a recipient
            mark_as_read_if_recipient
          end

          def new
            enforce_permission_to(:enter, :volunteering_events, event: event)
            @form = form(Decidim::Volunteering::Events::Admin::MessageForm).instance
            @current_tab = params[:tab]&.to_sym || :received
            @return_to = params[:return_to] # Store return URL

            # Set scope and scope_id if provided
            @form.scope = params[:scope] if params[:scope].present?
            @form.scope_id = params[:scope_id].to_i if params[:scope_id].present?

            # If no specific event, allow selection of multiple events
            if event.nil?
              @available_events = current_organization_events
            else
              # Prepare recipient data for specific event
              prepare_recipients_data
            end
          end

          def create
            enforce_permission_to(:enter, :volunteering_events, event: event)
            @current_tab = params[:tab]&.to_sym || :received
            @return_to = params.dig(:message, :return_to).presence || params[:return_to] # Get return URL from form or params

            if event.present?
              # Single event message
              @form = form(Decidim::Volunteering::Events::Admin::MessageForm).from_params(params)
              CreateMessage.call(@form, current_user, event) do
                on(:ok) do |message|
                  flash[:notice] = I18n.t("messages.create.success", scope: "decidim.volunteering.events.admin")

                  # Use return_to if provided and safe, otherwise default behavior
                  if @return_to.present? && safe_return_url?(@return_to)
                    redirect_to @return_to
                  else
                    redirect_to event_event_message_path(event, message, tab: @current_tab)
                  end
                end

                on(:no_recipients) do
                  prepare_recipients_data
                  flash.now[:alert] = I18n.t("messages.create.no_recipients", scope: "decidim.volunteering.events.admin")
                  render :new
                end

                on(:invalid) do
                  prepare_recipients_data
                  flash.now[:alert] = I18n.t("messages.create.error", scope: "decidim.volunteering.events.admin")
                  render :new
                end
              end
            else
              # Multiple events message - create separate message for each selected event
              selected_event_ids = params.dig(:message, :event_ids).to_a.reject(&:blank?).map(&:to_i)

              if selected_event_ids.empty?
                @form = form(Decidim::Volunteering::Events::Admin::MessageForm).from_params(params)
                @available_events = current_organization_events
                flash.now[:alert] = I18n.t("messages.create.no_events_selected", scope: "decidim.volunteering.events.admin")
                render :new
                return
              end

              # Validate basic message fields (title, content) before processing events
              basic_form = form(Decidim::Volunteering::Events::Admin::MessageForm).from_params(params)
              basic_form.event_ids = selected_event_ids # Set event_ids for validation

              unless basic_form.valid?
                @form = basic_form
                @available_events = current_organization_events
                flash.now[:alert] = I18n.t("messages.create.error", scope: "decidim.volunteering.events.admin")
                render :new
                return
              end

              created_messages = []
              failed_events = []
              skipped_events = []

              selected_event_ids.each do |event_id|
                # A Partner may only target own events.
                target_event = current_organization_events.find_by(id: event_id)
                next unless target_event

                # Create separate form for each event
                event_form = form(Decidim::Volunteering::Events::Admin::MessageForm).from_params(params)
                event_form.scope = "event"
                event_form.scope_id = target_event.id
                # For multiple events, we send to all participants automatically
                # Don't set recipient_ids - let CreateMessage handle it automatically

                CreateMessage.call(event_form, current_user, target_event) do
                  on(:ok) do |message|
                    created_messages << { message: message, event: target_event }
                  end

                  on(:no_recipients) do
                    skipped_events << target_event.title[I18n.locale.to_s].presence || target_event.title.values.first
                  end

                  on(:invalid) do
                    failed_events << target_event.title[I18n.locale.to_s].presence || target_event.title.values.first
                  end
                end
              end

              if created_messages.any? && failed_events.empty? && skipped_events.empty?
                flash[:notice] = I18n.t("messages.create.success_multiple",
                                        count: created_messages.count,
                                        scope: "decidim.volunteering.events.admin")
                redirect_to received_messages_path
              elsif created_messages.any? && (failed_events.any? || skipped_events.any?)
                message_parts = []
                message_parts << I18n.t("messages.create.success_multiple",
                                        count: created_messages.count,
                                        scope: "decidim.volunteering.events.admin")
                if skipped_events.any?
                  message_parts << I18n.t("messages.create.skipped_empty_events",
                                          skipped_events: skipped_events.join(", "),
                                          scope: "decidim.volunteering.events.admin")
                end
                if failed_events.any?
                  message_parts << I18n.t("messages.create.failed_events",
                                          failed_events: failed_events.join(", "),
                                          scope: "decidim.volunteering.events.admin")
                end
                flash[:notice] = message_parts.join(" ")
                redirect_to received_messages_path
              elsif skipped_events.any? && created_messages.empty? && failed_events.empty?
                @form = basic_form
                @available_events = current_organization_events
                flash.now[:alert] = I18n.t("messages.create.all_events_empty", scope: "decidim.volunteering.events.admin")
                render :new
              else
                @form = basic_form
                @available_events = current_organization_events
                flash.now[:alert] = I18n.t("messages.create.error", scope: "decidim.volunteering.events.admin")
                render :new
              end
            end
          end

          def reply
            enforce_permission_to(:enter, :volunteering_events, event: event)
            @original_message = find_message
            @current_tab = params[:tab]&.to_sym || :received

            # Check if reply is allowed
            unless @original_message.allow_reply? && @original_message.recipient?(current_user)
              flash[:alert] = I18n.t("messages.reply.not_allowed", scope: "decidim.volunteering.events.admin")
              if event
                redirect_to event_event_message_path(event, @original_message, tab: @current_tab)
              else
                redirect_to message_path(@original_message, tab: @current_tab)
              end
              return
            end

            # Create form for reply
            @form = form(Decidim::Volunteering::Events::Admin::ReplyForm).instance
            @form.original_message = @original_message
          end

          def send_reply
            enforce_permission_to(:enter, :volunteering_events, event: event)
            @original_message = find_message
            @current_tab = params[:tab]&.to_sym || :received

            # Check if reply is allowed
            unless @original_message.allow_reply? && @original_message.recipient?(current_user)
              flash[:alert] = I18n.t("messages.reply.not_allowed", scope: "decidim.volunteering.events.admin")
              if event
                redirect_to event_event_message_path(event, @original_message, tab: @current_tab)
              else
                redirect_to message_path(@original_message, tab: @current_tab)
              end
              return
            end

            @form = form(Decidim::Volunteering::Events::Admin::ReplyForm).from_params(params)
            @form.original_message = @original_message

            # Create reply message using MessageService for proper notifications
            if @form.valid?
              begin
                # Use MessageService.send_reply for proper notification handling
                reply_message = Decidim::Volunteering::Messaging::MessageService.send_reply(
                  @original_message,
                  current_user,
                  @form.content,
                  allow_reply: @form.allow_reply,
                  send_email_notification: @form.send_email_notification
                )

                if reply_message.nil?
                  Rails.logger.error("Reply message creation failed!")
                end
              rescue => e
                Rails.logger.error("Error creating reply message: #{e.message}")
                reply_message = nil
              end

              if reply_message&.persisted?
                flash[:notice] = I18n.t("messages.reply.success", scope: "decidim.volunteering.events.admin")
                if event
                  redirect_to event_event_message_path(event, reply_message, tab: :sent)
                else
                  redirect_to message_path(reply_message, tab: :sent)
                end
              else
                flash.now[:alert] = I18n.t("messages.reply.error", scope: "decidim.volunteering.events.admin")
                render :reply
              end
            else
              flash.now[:alert] = I18n.t("messages.reply.error", scope: "decidim.volunteering.events.admin")
              render :reply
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
            @messages_query ||= Decidim::Volunteering::Events::Admin::MessagesQuery.new(
              event: params[:event_id].present? ? event : nil,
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

          def find_message
            @message = messages_query.find_message(params[:id])
          end

          def mark_as_read_if_recipient
            Decidim::Volunteering::Messaging::MessageService.mark_as_read(@message, current_user)
          rescue => e
            Rails.logger.error "Error marking message as read: #{e.message}"
          end

          def prepare_recipients_data
            # Get all potential recipients related to this event
            @available_recipients = build_available_recipients

            # Handle preselected recipients if passed via params
            if params[:recipient_ids].present?
              recipient_ids = params[:recipient_ids].split(',').map(&:to_i)
              @form.recipient_ids = recipient_ids
              @preselected_recipients = find_recipients_by_ids(recipient_ids)
            else
              @preselected_recipients = []
            end
          end

          def build_available_recipients
            recipients = []

            # Add all event participants
            event_participants = event.applications.includes(:user)
            if event_participants.any?
              recipients << {
                id: "event_participants",
                name: "Wszyscy uczestnicy wydarzenia (#{event_participants.count})",
                type: :group,
                user_ids: event_participants.map(&:decidim_user_id)
              }
            end

            # Add individual participants (for granular selection)
            event.applications.includes(:user).each do |application|
              full_name = "#{application.first_name} #{application.last_name}".strip
              # Fall back to user.name if first_name/last_name are not available
              full_name = application.user.name if full_name.blank?

              recipients << {
                id: application.decidim_user_id.to_s,
                name: full_name,
                type: :user
              }
            end

            # Remove duplicates and sort
            recipients.uniq { |r| [r[:id], r[:type]] }.sort_by { |r| [r[:type] == :group ? 0 : 1, r[:name]] }
          end

          def find_recipients_by_ids(recipient_ids)
            recipients = []

            recipient_ids.each do |id|
              # Only find users that are related to this event (security check)
              user = find_user_related_to_event(id)
              if user
                # Find the user's application to get first_name and last_name
                application = event.applications.find_by(decidim_user_id: user.id)
                if application && application.first_name.present? && application.last_name.present?
                  # Create a custom object with the full name
                  user_with_full_name = OpenStruct.new(
                    id: user.id,
                    name: "#{application.first_name} #{application.last_name}".strip
                  )
                  recipients << user_with_full_name
                else
                  # Fall back to the original user name
                  recipients << user
                end
              end
            end

            recipients.compact
          end

          def find_user_related_to_event(user_id)
            user = Decidim::User.find_by(id: user_id)
            return nil unless user

            # Check if user is related to this event
            return user if user_in_event_applications?(user) || user_is_event_organizer?(user)

            nil
          end

          def user_in_event_applications?(user)
            event.applications.exists?(user: user)
          end

          def user_is_event_organizer?(user)
            event.user == user
          end

          def safe_return_url?(url)
            # Only allow relative URLs or URLs within the same domain
            return false if url.blank?

            begin
              uri = URI.parse(url)
              # Allow relative URLs (no host) or URLs with the same host as the current request
              uri.host.nil? || uri.host == request.host
            rescue URI::InvalidURIError
              false
            end
          end

          def event
            @event ||= Decidim::Volunteering::Event.find(params[:event_id]) if params[:event_id].present?
          end

          def current_organization_events
            scope = Decidim::Volunteering::Event.where(organization: current_organization)
            
            # Only admins can send messages to all events
            # Partners can only send messages to their own events
            if current_user.admin?
              scope.order(:title)
            elsif current_user.partner?
              scope.where(user: current_user).order(:title)
            else
              Decidim::Volunteering::Event.none
            end
          end

          def set_breadcrumb_item
            return {} if event.blank?

            controller_breadcrumb_items << {
              label: translated_attribute(event.title),
              url: edit_event_path(event),
              active: true,
              resource: event
            }
          end
        end
      end
    end
  end
end
