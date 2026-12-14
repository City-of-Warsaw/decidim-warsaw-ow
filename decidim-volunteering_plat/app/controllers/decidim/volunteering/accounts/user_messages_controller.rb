# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class UserMessagesController < ApplicationController
        include Decidim::FilterResource
        include Decidim::FilterableResource
        include Decidim::Paginable
        include Decidim::Volunteering::Accounts::UserMessagesFilterable
        include Decidim::Volunteering::Accounts::UserMessages::MessagesHelper
        helper Decidim::Volunteering::Accounts::SidebarHelper

        helper_method :current_tab, :unread_user_messages_count, :application, :offer,
                      :message_read_status_class, :message_sender_name, :can_reply_to_message?,
                      :cannot_reply_reason, :message_scope_display_name, :message_timestamp,
                      :truncated_message_content, :message_scope_with_context,
                      :can_send_email_notifications?, :messages_query, :preselected_recipient_ids

        def messages
          redirect_to messages_received_individual_user_applications_path(application_id: params[:application_id])
        end

        def received
          enforce_permission_to(:view, :user_application, application:)
          @current_tab = :received
          @messages = collection
          render :index
        end

        def sent
          enforce_permission_to(:view, :user_application, application:)
          @current_tab = :sent
          @messages = collection
          render :index
        end

        def show
          enforce_permission_to(:view, :user_application, application:)
          @message = messages_query.find_message(params[:id])
          @current_tab = params[:tab]&.to_sym || :received

          return redirect_to messages_received_individual_user_applications_path(application_id: application.id) unless @message

          # Mark message as read if current user is a recipient
          mark_message_as_read
        end

        def reply
          enforce_permission_to(:view, :user_application, application:)
          @original_message = messages_query.find_message(params[:id])
          @current_tab = params[:tab]&.to_sym || :received

          return redirect_to messages_received_individual_user_applications_path(application_id: application.id) unless @original_message

          # Check if this is a case where former leader needs reply redirect FIRST
          if should_redirect_reply_to_current_leader?(@original_message)
            redirect_to_current_leader_reply(@original_message)
            return
          end

          # Check if reply is allowed using service
          permission_validator = Decidim::Volunteering::Accounts::UserMessages::ValidateReplyPermissions.new(
            message: @original_message,
            user: current_user,
            application:
          )

          unless permission_validator.call
            flash[:alert] = I18n.t("reply.not_allowed", scope: "decidim.volunteering.offers.user_messages")
            redirect_to message_individual_user_applications_path(application_id: application.id, id: @original_message.id, tab: @current_tab)
            return
          end

          # Create form for reply
          @form = form(Decidim::Volunteering::Accounts::UserMessages::ReplyForm).instance
          @form.original_message = @original_message
        end

        def send_reply
          enforce_permission_to(:view, :user_application, application:)
          @original_message = messages_query.find_message(params[:id])
          @current_tab = params[:tab]&.to_sym || :received

          return redirect_to messages_received_individual_user_applications_path(application_id: application.id) unless @original_message

          # Check if this is a case where former leader needs reply redirect FIRST
          if should_redirect_reply_to_current_leader?(@original_message)
            redirect_to_current_leader_reply(@original_message)
            return
          end

          # Validate reply permissions including task team membership
          validation_service = Decidim::Volunteering::Accounts::UserMessages::ValidateReplyPermissions.new(
            message: @original_message,
            user: current_user,
            application: application
          )
          
          unless validation_service.call
            flash[:alert] = I18n.t("reply.not_allowed_membership", scope: "decidim.volunteering.offers.user_messages")
            redirect_to message_individual_user_applications_path(application_id: application.id, id: @original_message.id, tab: @current_tab)
            return
          end

          @form = form(Decidim::Volunteering::Accounts::UserMessages::ReplyForm).from_params(params)
          @form.original_message = @original_message

          Decidim::Volunteering::Accounts::UserMessages::SendReply.call(@form, @original_message, current_user) do
            on(:ok) do |reply_message|
              flash[:notice] = I18n.t("reply.success", scope: "decidim.volunteering.offers.user_messages")
              if reply_message&.persisted?
                redirect_to message_individual_user_applications_path(application_id: application.id, id: reply_message.id, tab: :sent)
              else
                # Fallback to sent messages list if reply_message is nil or not persisted
                redirect_to messages_sent_individual_user_applications_path(application_id: application.id)
              end
            end

            on(:leader_removed) do
              flash[:alert] = I18n.t("reply.leader_removed", scope: "decidim.volunteering.offers.user_messages")
              redirect_to message_individual_user_applications_path(application_id: application.id, id: @original_message.id, tab: @current_tab)
            end

            on(:former_leader_replying) do
              flash[:alert] = I18n.t("reply.former_leader_cannot_reply", scope: "decidim.volunteering.offers.user_messages")
              redirect_to message_individual_user_applications_path(application_id: application.id, id: @original_message.id, tab: @current_tab)
            end

            on(:leader_available) do
              flash[:alert] = I18n.t("reply.leader_available", scope: "decidim.volunteering.offers.user_messages")
              redirect_to message_individual_user_applications_path(application_id: application.id, id: @original_message.id, tab: @current_tab)
            end

            on(:leader_cannot_reply_to_organizer) do
              flash[:alert] = I18n.t("reply.leader_cannot_reply_to_organizer", scope: "decidim.volunteering.offers.user_messages")
              redirect_to message_individual_user_applications_path(application_id: application.id, id: @original_message.id, tab: @current_tab)
            end

            on(:not_allowed) do
              flash[:alert] = I18n.t("reply.not_allowed", scope: "decidim.volunteering.offers.user_messages")
              redirect_to message_individual_user_applications_path(application_id: application.id, id: @original_message.id, tab: @current_tab)
            end

            on(:invalid) do
              flash.now[:alert] = I18n.t("reply.error", scope: "decidim.volunteering.offers.user_messages")
              render :reply
            end
          end
        end

        # Task team messaging actions
        def new_task_team_message
          enforce_permission_to(:message_task_team_members, :task_team, task_team:, application:)
          @task_team = task_team
          @form = form(Decidim::Volunteering::Accounts::UserMessages::TaskTeamMessageForm).instance
          @recipients = prepare_task_team_recipients
          @preselected_recipient_ids = params[:recipient_ids] || []

          if @recipients.blank?
            # Check if leader is the only member
            if @task_team.members.count == 1 && current_user&.is_task_team_leader?(@task_team, application)
              flash[:alert] = I18n.t("task_team_message.leader_only_member", scope: "decidim.volunteering.offers.user_messages")
            else
              flash[:alert] = I18n.t("task_team_message.no_recipients_error", scope: "decidim.volunteering.offers.user_messages")
            end
            redirect_to individual_task_team_path(application_id: params[:application_id], id: @task_team.id)
          end
        end

        def send_task_team_message
          @task_team = task_team
          @form = form(Decidim::Volunteering::Accounts::UserMessages::TaskTeamMessageForm).from_params(params)

          # Check if this is a message to the leader/institution or to team members
          is_message_to_leader_or_institution = @form.recipient_ids.any? do |id|
            id.start_with?("institution_") || (@task_team.leader&.application&.user&.id && id == @task_team.leader.application.user.id.to_s)
          end

          if is_message_to_leader_or_institution
            # Team member sends a message to the leader/institution
            enforce_permission_to(:message_task_team_leader, :task_team, task_team: @task_team, application:)
          else
            # Leader sends a message to team members
            enforce_permission_to(:message_task_team_members, :task_team, task_team: @task_team, application:)
          end

          Decidim::Volunteering::Accounts::UserMessages::SendTaskTeamMessage.call(@form, @task_team, application, current_user) do
            on(:ok) do
              flash[:notice] = I18n.t("task_team_message.success", scope: "decidim.volunteering.offers.user_messages")
              # redirect to task team details page
              redirect_to details_individual_user_applications_path(application_id: params[:application_id])
            end

            on(:not_allowed) do
              @recipients = prepare_recipients_for_error_handling
              flash.now[:alert] = I18n.t("task_team_message.not_allowed", scope: "decidim.volunteering.offers.user_messages")
              render_appropriate_form
            end

            on(:invalid) do
              @recipients = prepare_recipients_for_error_handling
              flash.now[:alert] = I18n.t("task_team_message.error", scope: "decidim.volunteering.offers.user_messages")
              render_appropriate_form
            end
          end
        end

        def message_task_team_leader
          enforce_permission_to(:message_task_team_leader, :task_team, task_team:, application:)
          @task_team = task_team
          @form = form(Decidim::Volunteering::Accounts::UserMessages::TaskTeamMessageForm).instance

          # Additional check: ensure leader is still in the task team
          if @task_team.leader.present? && !@task_team.members.exists?(application: @task_team.leader.application)
            flash[:alert] = I18n.t("task_team_message.leader_not_in_team", scope: "decidim.volunteering.offers.user_messages")
            redirect_to individual_task_team_path(application_id: params[:application_id], id: @task_team.id)
            return
          end

          # Recipient selection logic:
          # - If the team has a leader -> send to the leader
          # - If there is no leader -> send to the institution (all organizers will see)
          @recipients = if @task_team.leader.present?
                          [{
                            id: @task_team.leader.application.user.id.to_s,
                            name: "#{@task_team.leader.application.user.additional_data.first_name} #{@task_team.leader.application.user.additional_data.last_name} (#{t("activemodel.attributes.offer_task_team.leader")})"
                          }]
                        else
                          [{
                            id: "institution_#{@task_team.offer.institution.id}",
                            name: I18n.t("organizers", scope: "decidim.volunteering.offers.user_applications.my_task_teams")
                          }]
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
          @messages_query ||= Decidim::Volunteering::Accounts::UserMessagesQuery.new(
            current_user:,
            current_organization:,
            offer:,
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
        rescue StandardError => e
          Rails.logger.error "Error marking message as read: #{e.message}"
        end

        def find_message
          @message ||= Decidim::Volunteering::Messaging::Message.find(params[:id])
        end

        # Returns count of unread messages for current user
        def unread_user_messages_count
          @unread_user_messages_count ||= messages_query.unread_messages_count
        end

        def application
          return nil unless params[:application_id]

          @application ||= Decidim::Volunteering::Accounts::FindApplicationQuery.new(
            application_id: params[:application_id],
            current_user:,
            current_organization:
          ).call
        end

        def offer
          @offer ||= application&.offer
        end

        def can_send_email_notifications?
          current_user&.organizer?
        end

        def preselected_recipient_ids
          @preselected_recipient_ids ||= params[:recipient_ids] || []
        end

        def task_team
          return nil unless params[:id] # task team id is in the :id parameter

          @task_team ||= application&.offer&.task_teams&.find(params[:id])

          @task_team
        rescue StandardError => e
          Rails.logger.error "task_team - Error finding task team: #{e.message}"
          nil
        end

        def prepare_task_team_recipients
          return [] unless @task_team

          # Exclude current user from the recipients list
          all_recipients = @task_team.members.includes(application: :user).reject { |member| member.application.user.id == current_user.id }.map do |member|
            {
              id: member.application.user.id.to_s,
              name: member.application.user.name,
              is_leader: member.leader?
            }
          end

          # If specific recipient_ids are provided, filter to only include those
          preselected_ids = params[:recipient_ids]
          if preselected_ids.present?
            # Convert to array if it's a single string
            preselected_ids = Array(preselected_ids).map(&:to_s)
            
            Rails.logger.debug "Preselected IDs: #{preselected_ids.inspect}"
            Rails.logger.debug "All recipients: #{all_recipients.map { |r| r[:id] }.inspect}"
            
            # Filter recipients to only include the preselected ones
            filtered_recipients = all_recipients.select { |recipient| preselected_ids.include?(recipient[:id]) }
            
            Rails.logger.debug "Filtered recipients: #{filtered_recipients.inspect}"
            
            # If no recipients found after filtering, log warning but return all recipients
            # This prevents the "No recipients available" error
            if filtered_recipients.empty?
              Rails.logger.warn "No recipients found for preselected IDs: #{preselected_ids.inspect}. Available IDs: #{all_recipients.map { |r| r[:id] }.inspect}"
              # Return all recipients as fallback
              all_recipients
            else
              filtered_recipients
            end
          else
            # Return all recipients if no specific selection
            all_recipients
          end
        rescue StandardError => e
          Rails.logger.error "Error preparing task team recipients: #{e.message}"
          Rails.logger.error e.backtrace.join("\n")
          []
        end

        def prepare_recipients_for_error_handling
          # Determine if this is a member-to-leader message or leader-to-members message
          # by checking the recipient_ids in the form params

          # Check if this is a message to leader/institution
          # Check if this is a message to leader (no more institution support)
          is_message_to_leader = @form.recipient_ids.present? && @form.recipient_ids.any? do |id|
            id.to_s == @task_team.leader&.application&.user&.id.to_s
          end

          if is_message_to_leader
            # This is a member-to-leader message
            if @task_team.leader.present?
              [{
                id: @task_team.leader.application.user.id.to_s,
                name: "#{@task_team.leader.application.user.additional_data.first_name} #{@task_team.leader.application.user.additional_data.last_name} (#{t("activemodel.attributes.offer_task_team.leader")})"
              }]
            else
              [{ id: "institution_#{@task_team.offer.institution.id}", name: @task_team.offer.institution.display_name }]
            end
          else
            # This is a leader-to-members message
            recipients = prepare_task_team_recipients
            recipients || []
          end
        rescue StandardError => e
          Rails.logger.error "Error in prepare_recipients_for_error_handling: #{e.message}"
          Rails.logger.error e.backtrace.join("\n")
          []
        end

        def render_appropriate_form
          # Determine which form to render based on the recipients
          # Safety check for nil recipients
          return render :new_task_team_message if @recipients.nil? || @recipients.empty?

          # Check if this is a message to leader/institution
          is_message_to_leader_or_institution = @recipients.any? do |recipient|
            recipient[:id].to_s.start_with?("institution_") ||
              recipient[:id].to_s == @task_team.leader&.user&.id.to_s
          end

          if is_message_to_leader_or_institution
            render :message_task_team_leader
          else
            render :new_task_team_message
          end
        end

        def should_redirect_reply_to_current_leader?(message)
          return false unless message.task_team?
          
          task_team = message.task_team
          return false unless task_team
          
          # Check if original sender is still in the team
          sender_membership = task_team.members.left_outer_joins(application: :user).find_by(application: { user: message.sender })
          return false unless sender_membership # Sender not in team anymore, different handling needed
          
          # Check if this was a group message (multiple recipients within the task team)
          team_member_user_ids = task_team.members.joins(application: :user).pluck(:decidim_user_id)
          team_member_recipients_count = message.message_recipients
                                              .where(decidim_recipient_id: team_member_user_ids)
                                              .count
          
          # If this was a group message but sender is no longer leader, redirect replies
          team_member_recipients_count > 1 && !sender_membership.leader?
        end

        def redirect_to_current_leader_reply(original_message)
          task_team = original_message.task_team
          
          # Get current leader or fallback to organizer
          if task_team.leader&.leader_confirmed_at.present?
            flash[:notice] = I18n.t("reply.redirected_to_current_leader", scope: "decidim.volunteering.offers.user_messages")
            redirect_to message_leader_individual_task_team_path(application.id, task_team)
          else
            flash[:notice] = I18n.t("reply.redirected_to_organizer", scope: "decidim.volunteering.offers.user_messages")
            redirect_to new_message_individual_task_team_path(application.id, task_team, 
                                                            recipient_ids: "institution_#{task_team.offer.institution.id}")
          end
        end
      end
    end
  end
end
