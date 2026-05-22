# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class MessagesController < ApplicationController
          include Decidim::FilterResource
          include Decidim::FilterableResource
          include Decidim::Admin::Filterable
          include Decidim::Paginable
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::MessagesHelper
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          layout "decidim/admin/offers/offer"

          helper_method :current_tab

          before_action :block_admin_access
          before_action :check_offer_modifiable, only: [:new, :create, :reply, :send_reply]

          def index
            enforce_permission_to(:manage, :messages, offer:)
            redirect_to received_offer_messages_path(offer)
          end

          def received
            enforce_permission_to(:manage, :messages, offer:)
            @current_tab = :received
            @messages = collection
            render :index
          end

          def sent
            enforce_permission_to(:manage, :messages, offer:)
            @current_tab = :sent
            @messages = collection
            render :index
          end

          def show
            enforce_permission_to(:manage, :messages, offer:)
            @message = find_message
            @current_tab = params[:tab]&.to_sym || :received

            # Mark message as read if current user is a recipient
            mark_as_read_if_recipient
          end

          def new
            enforce_permission_to(:manage, :messages, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::MessageForm).instance
            @current_tab = params[:tab]&.to_sym || :received
            @return_to = params[:return_to] # Store return URL

            # Set scope and scope_id if provided
            @form.scope = params[:scope] if params[:scope].present?
            @form.scope_id = params[:scope_id].to_i if params[:scope_id].present?

            # Prepare recipient data
            prepare_recipients_data
          end

          def create
            enforce_permission_to(:manage, :messages, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::MessageForm).from_params(params)
            @current_tab = params[:tab]&.to_sym || :received
            @return_to = @form.return_to.presence || params[:return_to] # Get return URL from form or params

            CreateMessage.call(@form, current_user, offer) do
              on(:ok) do |message|
                flash[:notice] = I18n.t("messages.create.success", scope: "decidim.volunteering.offers.admin")

                # Use return_to if provided and safe, otherwise default behavior
                if @return_to.present? && safe_return_url?(@return_to)
                  redirect_to @return_to
                else
                  redirect_to offer_message_path(offer, message, tab: @current_tab)
                end
              end

              on(:no_recipients) do
                prepare_recipients_data
                flash.now[:alert] = I18n.t("messages.create.no_recipients", scope: "decidim.volunteering.offers.admin")
                render :new
              end

              on(:invalid) do
                prepare_recipients_data
                flash.now[:alert] = I18n.t("messages.create.error", scope: "decidim.volunteering.offers.admin")
                render :new
              end
            end
          end

          def reply
            enforce_permission_to(:manage, :messages, offer:)
            @original_message = find_message
            @current_tab = params[:tab]&.to_sym || :received

            # Check if reply is allowed
            unless @original_message.allow_reply? && @original_message.recipient?(current_user)
              flash[:alert] = I18n.t("messages.reply.not_allowed", scope: "decidim.volunteering.offers.admin")
              redirect_to offer_message_path(offer, @original_message, tab: @current_tab)
              return
            end

            # Create form for reply
            @form = form(Decidim::Volunteering::Offers::Admin::ReplyForm).instance
            @form.original_message = @original_message
          end

          def send_reply
            enforce_permission_to(:manage, :messages, offer:)
            @original_message = find_message
            @current_tab = params[:tab]&.to_sym || :received

            # Check if reply is allowed
            unless @original_message.allow_reply? && @original_message.recipient?(current_user)
              flash[:alert] = I18n.t("messages.reply.not_allowed", scope: "decidim.volunteering.offers.admin")
              redirect_to offer_message_path(offer, @original_message, tab: @current_tab)
              return
            end

            @form = form(Decidim::Volunteering::Offers::Admin::ReplyForm).from_params(params)
            @form.original_message = @original_message

            # Use MessageService.send_reply for proper notification handling
            if @form.valid?
              reply_message = Decidim::Volunteering::Messaging::MessageService.send_reply(
                @original_message,
                current_user,
                @form.content,
                allow_reply: @form.allow_reply,
                send_email_notification: @form.send_email_notification
              )

              if reply_message&.persisted?
                flash[:notice] = I18n.t("messages.reply.success", scope: "decidim.volunteering.offers.admin")
                redirect_to offer_message_path(offer, reply_message, tab: :sent)
              else
                flash.now[:alert] = I18n.t("messages.reply.error", scope: "decidim.volunteering.offers.admin")
                render :reply
              end
            else
              flash.now[:alert] = I18n.t("messages.reply.error", scope: "decidim.volunteering.offers.admin")
              render :reply
            end
          end

          private

          def block_admin_access
            if current_user&.admin?
              flash[:alert] = I18n.t("not_authorized", scope: "decidim.volunteering.offers.admin.messages")
              redirect_to decidim_admin_volunteering_offers.offers_path
            end
          end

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
            @messages_query ||= Decidim::Volunteering::Offers::Admin::MessagesQuery.new(
              offer: offer,
              current_user: current_user,
              current_organization: current_organization
            )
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
            # Get all potential recipients related to this offer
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

            # Fix N+1: Single query, group in Ruby instead of multiple queries per status
            all_applications = offer.applications.includes(:user).to_a
            grouped_by_status = all_applications.group_by(&:application_status)

            # Build groups from cached data
            grouped_by_status.each do |status, applications|
              next if applications.empty?

              recipients << {
                id: "status_#{status}",
                name: "#{I18n.t("statuses.#{status}", scope: "decidim.volunteering.offers.user_applications")} (#{applications.count})",
                type: :group,
                user_ids: applications.map(&:decidim_user_id)
              }
            end

            # Build individual recipients from same cached data
            all_applications.each do |application|
              full_name = "#{application.first_name} #{application.last_name}".strip
              # Fall back to user.name if first_name/last_name are not available
              full_name = application.user.name if full_name.blank?

              recipients << {
                id: application.decidim_user_id.to_s,
                name: "#{full_name} - #{I18n.t("statuses.#{application.application_status}", scope: "decidim.volunteering.offers.user_applications")}",
                type: :user
              }
            end

            # Remove duplicates and sort
            recipients.uniq { |r| [r[:id], r[:type]] }.sort_by { |r| [r[:type] == :group ? 0 : 1, r[:name]] }
          end

          def find_recipients_by_ids(recipient_ids)
            # Fix N+1: Preload users and applications, and cache offer-related user IDs
            users = Decidim::User.where(id: recipient_ids).index_by(&:id)
            applications = offer.applications
              .where(decidim_user_id: recipient_ids)
              .index_by(&:decidim_user_id)
            
            # Cache user IDs related to offer to avoid N+1 exists? calls
            offer_application_user_ids = offer.applications.pluck(:decidim_user_id).to_set
            offer_institution_organizer_ids = offer.institution.organizers.pluck(:id).to_set

            recipient_ids.filter_map do |id|
              user = users[id.to_i]
              next unless user
              
              # Check if user is related to offer using cached sets
              is_related = offer_application_user_ids.include?(user.id) ||
                           offer_institution_organizer_ids.include?(user.id)
              next unless is_related

              application = applications[user.id]
              if application&.first_name.present? && application&.last_name.present?
                OpenStruct.new(id: user.id, name: "#{application.first_name} #{application.last_name}".strip)
              else
                user
              end
            end
          end
          
          # Check if user is related to offer in any way
          def user_related_to_offer?(user)
            user_in_offer_applications?(user) ||
              user_is_offer_organizer?(user)
          end

          def find_user_related_to_offer(user_id)
            user = Decidim::User.find_by(id: user_id)
            return nil unless user

            # Check if user is related to this offer in any way
            return user if user_in_offer_applications?(user) ||
                           user_is_offer_organizer?(user)

            nil
          end

          def user_in_offer_applications?(user)
            offer.applications.exists?(user: user)
          end

          def user_is_offer_organizer?(user)
            offer.institution.organizers.include?(user)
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
        end
      end
    end
  end
end
