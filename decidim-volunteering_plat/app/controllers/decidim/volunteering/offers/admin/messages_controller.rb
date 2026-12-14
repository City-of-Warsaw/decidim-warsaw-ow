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
          include Decidim::Volunteering::Offers::Admin::MessagesFilterable
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::MessagesHelper
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck
          helper Decidim::VolunteeringPlat::TagsHelper

          layout "decidim/admin/offers/offer"

          VISIBLE_VOLUNTEERS_LIMIT = 10

          helper_method :current_tab, :offer_has_volunteers?, :paginated_volunteers, :available_positions,
                        :available_task_teams, :available_offer_tags, :volunteers_search_query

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
            recipient_ids = normalize_recipient_ids(params[:recipient_ids])
            @form.volunteer_ids = recipient_ids
            @form.recipient_ids = recipient_ids
            @form.selection_mode = default_selection_mode(recipient_ids)
            @current_tab = params[:tab]&.to_sym || :received
            @return_to = params[:return_to] # Store return URL

            # Set scope and scope_id if provided
            @form.scope = params[:scope] if params[:scope].present?
            @form.scope_id = params[:scope_id].to_i if params[:scope_id].present?
            @form.position_ids = params[:position_ids] if params[:position_ids].present?
            @form.offer_tag_ids = params[:tag_ids] if params[:tag_ids].present?
            @form.task_team_ids = params[:task_team_ids] if params[:task_team_ids].present?
            @form.application_statuses = params[:application_statuses] if params[:application_statuses].present?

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

          def recipients_preview
            enforce_permission_to(:manage, :messages, offer:)

            preview = MessageRecipientsPreviewService.call(
              offer: offer,
              selection_mode: preview_params[:selection_mode],
              application_statuses: preview_params[:application_statuses],
              position_ids: preview_params[:position_ids],
              task_team_ids: preview_params[:task_team_ids],
              offer_tag_ids: preview_params[:offer_tag_ids]
            )

            render json: preview
          end

          def available_volunteers
            enforce_permission_to(:manage, :messages, offer:)

            render partial: "decidim/volunteering/offers/admin/messages/people_volunteers_table",
                   locals: {
                     paginated_volunteers: paginated_volunteers,
                     search_query: volunteers_search_query,
                     selected_ids: selected_volunteer_ids_for_ordering
                   }
          end

          private

          def preview_params
            params.permit(:selection_mode, application_statuses: [], position_ids: [], task_team_ids: [], offer_tag_ids: [])
          end

          def default_selection_mode(recipient_ids)
            return params[:selection_mode] if params[:selection_mode].present?
            return Decidim::Volunteering::Offers::Admin::MessageForm::SELECTION_MODE_PEOPLE if recipient_ids.any?

            Decidim::Volunteering::Offers::Admin::MessageForm::SELECTION_MODE_CRITERIA
          end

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
            recipient_ids = Array(@form.recipient_ids).map(&:to_i).reject(&:zero?)
            recipient_ids = normalize_recipient_ids(params[:recipient_ids]) if recipient_ids.blank?

            if recipient_ids.any?
              @form.recipient_ids = recipient_ids
              @form.volunteer_ids = recipient_ids if Array(@form.volunteer_ids).map(&:to_i).reject(&:zero?).blank?
              @preselected_recipients = find_recipients_by_ids(recipient_ids)
            else
              @preselected_recipients = []
            end
          end

          def normalize_recipient_ids(raw)
            case raw
            when Array
              raw.flatten.map(&:to_i).reject(&:zero?)
            when String
              raw.split(",").map(&:to_i).reject(&:zero?)
            else
              []
            end
          end

          def offer_has_volunteers?
            @offer_has_volunteers ||= offer.applications.exists?
          end

          def paginated_volunteers
            @paginated_volunteers ||= filtered_offer_applications
                                        .page(params[:page])
                                        .per(VISIBLE_VOLUNTEERS_LIMIT)
          end

          def filtered_offer_applications
            scope = offer.applications.includes(user: :additional_data)

            query = volunteers_search_query
            matched_ids = Decidim::Volunteering::Offers::NameBlindIndex.matching_application_ids(
              query,
              application_ids: scope.unscope(:includes).select(:id)
            )
            scope = scope.where(id: matched_ids) unless matched_ids.nil?

            order_offer_applications(scope).includes(user: :additional_data)
          end

          def order_offer_applications(scope)
            selected_ids = selected_volunteer_ids_for_ordering
            records = scope.unscope(:order).to_a.uniq(&:id)
            sorted = records.sort do |left, right|
              comparison = selected_rank(left, selected_ids) <=> selected_rank(right, selected_ids)
              comparison = Decidim::Volunteering::Offers::NameBlindIndex.normalize(left.first_name) <=> Decidim::Volunteering::Offers::NameBlindIndex.normalize(right.first_name) if comparison.zero?
              comparison = Decidim::Volunteering::Offers::NameBlindIndex.normalize(left.last_name) <=> Decidim::Volunteering::Offers::NameBlindIndex.normalize(right.last_name) if comparison.zero?
              comparison = left.id <=> right.id if comparison.zero?
              comparison
            end
            Decidim::Volunteering::Offers::OfferApplicationNameOrder.preserve(sorted)
          end

          def selected_rank(application, selected_ids)
            selected_ids.include?(application.decidim_user_id) ? 0 : 1
          end

          def selected_volunteer_ids_for_ordering
            ids = Array(params[:selected_ids]).map(&:to_i).reject(&:zero?)
            return ids.uniq if ids.any?

            Array(@form&.volunteer_ids).map(&:to_i).reject(&:zero?).uniq
          end

          def volunteers_search_query
            params[:search].to_s.strip
          end

          def available_positions
            @available_positions ||= offer.positions.order(:title)
          end

          def available_task_teams
            @available_task_teams ||= offer.task_teams.order(:name)
          end

          def available_offer_tags
            @available_offer_tags ||= offer.offer_tags.order(:name)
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
