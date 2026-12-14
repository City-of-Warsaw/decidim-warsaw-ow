# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class AcceptedVolunteersController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::FilterResource
          include Decidim::FilterableResource
          include Decidim::Admin::Filterable
          include Decidim::Paginable
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck
          include Decidim::Volunteering::Offers::Admin::OfferApplicationNameSorting
          helper Volunteering::Admin::FilterableHelper

          helper_method :positions_options, :tags_options, :task_teams_for_accepted_volunteer, :positions_for_accepted_volunteer, :acceptance_date, :work_card_exists?, :work_card,
                        :positions_select_options, :get_tags, :has_offer_events?, :applied_filter?

          before_action :check_offer_modifiable, only: [
            :bulk_assign_tag, :bulk_delete_tag, :bulk_assign_position, :bulk_delete_position,
            :bulk_create_work_cards, :bulk_delete_create_work_cards, :send_message_to_all
          ]

          def index
            enforce_permission_to(:manage, :accepted_volunteers, offer:)
            @accepted_volunteers = paginate(filtered_collection)
            @tags = get_tags
            @redirected = params[:redirect]
            @offer_events = Decidim::Volunteering::Offers::OfferEvent
                              .where(decidim_volunteering_offer_id: offer.id)
                              .order(start_date: :asc)
            @all_filtered_ids = collection.pluck(:id)
            @total_count = @all_filtered_ids.count
            @any_work_card_exists = Decidim::Volunteering::WorkCard.not_withdrawn.exists?(
              decidim_volunteering_offer_id: offer.id,
              application: filtered_collection
            )
            render layout: "decidim/admin/offers/offer"
          end

          def send_message_to_all
            enforce_permission_to(:manage, :accepted_volunteers, offer:)
            return_url = offer_accepted_volunteers_path(offer)

            if BulkSendMessageRedirectParams.filters_applied?(filter_params)
              redirect_to new_offer_message_path(
                offer,
                BulkSendMessageRedirectParams.for_accepted_volunteers(filters: filter_params).merge(
                  tab: :sent,
                  return_to: return_url
                )
              )
              return
            end

            recipient_ids = collection.pluck(:decidim_user_id).join(",")

            if recipient_ids.blank?
              flash[:alert] = I18n.t("messages.no_recipients_selected", scope: "decidim.volunteering.offers.admin")
              redirect_back fallback_location: return_url
              return
            end

            redirect_to new_offer_message_path(offer, recipient_ids:, tab: :sent, return_to: return_url)
          end

          def bulk_create_work_cards
            enforce_permission_to(:manage, :accepted_volunteers, offer:)
            @application_ids = resolve_ids_for_bulk
            @edit = params[:edit]

            Decidim::Volunteering::Offers::Admin::BulkCreateWorkCards.call(offer, current_user, @application_ids, @edit) do
              on(:ok) do
                flash[:notice] = I18n.t("decidim.volunteering.admin.accepted_volunteers.bulk_create.success")
                if @edit == "true"
                  redirect_to edit_offer_work_cards_bulk_index_path(offer_id: offer.id, work_card_ids: @work_card_ids.join(","), q: filter_params)
                else
                  redirect_to offer_work_cards_path(offer_id: offer.id, q: filter_params)
                end
              end

              on(:invalid) do
                flash[:alert] = I18n.t("decidim.volunteering.admin.accepted_volunteers.bulk_create.error")
                redirect_to offer_work_cards_path(offer_id: offer.id, q: filter_params)
              end
            end
          end

          def bulk_delete_create_work_cards
            enforce_permission_to(:manage, :accepted_volunteers, offer:)
            @application_ids = resolve_ids_for_bulk

            Decidim::Volunteering::Offers::Admin::BulkDeleteCreateWorkCards.call(offer, current_user, @application_ids) do
              on(:ok) do
                flash[:notice] = I18n.t("decidim.volunteering.admin.accepted_volunteers.bulk_overwrite.success")
                redirect_to offer_work_cards_path(offer_id: offer.id, q: filter_params)
              end

              on(:invalid) do
                flash[:alert] = I18n.t("decidim.volunteering.admin.accepted_volunteers.bulk_overwrite.error")
                redirect_to offer_work_cards_path(offer_id: offer.id, q: filter_params)
              end
            end
          end

          def bulk_assign_tag
            enforce_permission_to(:manage, :accepted_volunteers, offer:)

            @application_ids = resolve_ids_for_bulk
            @tag_id = params[:tag_id]
            @tag = Decidim::Volunteering::Offers::OfferTag.find(@tag_id)

            Decidim::Volunteering::Offers::Tags::Admin::BulkAssignTagToOfferApplications.call(offer, current_user, @tag, @application_ids) do
              on(:ok) do
                flash[:notice] = I18n.t("decidim.volunteering.offers.user_applications.assign_tag_success")
                redirect_to offer_accepted_volunteers_path(offer_id: offer.id, q: filter_params)
              end

              on(:ok_with_skipped) do |tag, skipped_count, assigned_count|
                flash[:warning] = I18n.t("decidim.volunteering.offers.user_applications.assign_tag_success_with_skipped",
                                         assigned: assigned_count, skipped: skipped_count)
                redirect_to offer_accepted_volunteers_path(offer_id: offer.id, q: filter_params)
              end

              on(:invalid) do |error_code|
                flash[:alert] = case error_code
                                when :application_not_found
                                  I18n.t("decidim.volunteering.offers.user_applications.application_not_found")
                                when :tag_not_found
                                  I18n.t("decidim.volunteering.offers.user_applications.tag_not_found")
                                when :tag_already_assigned
                                  I18n.t("decidim.volunteering.offers.user_applications.tag_already_assigned")
                                else
                                  I18n.t("decidim.volunteering.offers.user_applications.assign_tag_cannot")
                                end
                redirect_to offer_accepted_volunteers_path(offer_id: offer.id, q: filter_params)
              end
            end
          end

          def bulk_delete_tag
            enforce_permission_to(:manage, :accepted_volunteers, offer:)
            @application_ids = resolve_ids_for_bulk
            @tag_id = params[:tag_id]
            @tag = Decidim::Volunteering::Offers::OfferTag.find(@tag_id)

            Decidim::Volunteering::Offers::Tags::Admin::BulkDeleteTagFromOfferApplications.call(offer, current_user, @tag, @application_ids) do
              on(:ok) do
                flash[:notice] = I18n.t("decidim.volunteering.offers.user_applications.delete_tag_success")
                redirect_to offer_accepted_volunteers_path(offer_id: offer.id, q: filter_params)
              end

              on(:invalid) do |error_code|
                flash[:alert] = case error_code
                                when :application_not_found
                                  I18n.t("decidim.volunteering.offers.user_applications.application_not_found")
                                when :tag_not_found
                                  I18n.t("decidim.volunteering.offers.user_applications.tag_not_found")
                                else
                                  I18n.t("decidim.volunteering.offers.user_applications.delete_tag_cannot")
                                end
                redirect_to offer_accepted_volunteers_path(offer_id: offer.id, q: filter_params)
              end
            end
          end

          def bulk_assign_position
            enforce_permission_to(:manage, :accepted_volunteers, offer:)
            @application_ids = resolve_ids_for_bulk
            @position_id = params[:position_id]
            @position = Decidim::Volunteering::Position.find(@position_id)

            Decidim::Volunteering::Offers::Positions::Admin::BulkAssignPositionToOfferApplications.call(offer, current_user, @position, @application_ids) do
              on(:ok) do
                flash[:notice] = I18n.t("decidim.volunteering.offers.user_applications.assign_position_success")
                redirect_to offer_accepted_volunteers_path(offer_id: offer.id, q: filter_params)
              end

              on(:ok_with_skipped) do |applications, skipped_count, assigned_count|
                flash[:warning] = I18n.t("decidim.volunteering.offers.user_applications.assign_position_success_with_skipped",
                                         assigned: assigned_count, skipped: skipped_count)
                redirect_to offer_accepted_volunteers_path(offer_id: offer.id, q: filter_params)
              end

              on(:invalid) do |error_code|
                flash[:alert] = case error_code
                                when :application_not_found
                                  I18n.t("decidim.volunteering.offers.user_applications.application_not_found")
                                when :position_not_found
                                  I18n.t("decidim.volunteering.offers.user_applications.position_not_found")
                                when :position_already_assigned
                                  I18n.t("decidim.volunteering.offers.user_applications.position_already_assigned")
                                else
                                  I18n.t("decidim.volunteering.offers.user_applications.assign_position_cannot")
                                end
                redirect_to offer_accepted_volunteers_path(offer_id: offer.id, q: filter_params)
              end
            end
          end

          def bulk_delete_position
            enforce_permission_to(:manage, :accepted_volunteers, offer:)
            @application_ids = resolve_ids_for_bulk
            @position_id = params[:position_id]
            @position = Decidim::Volunteering::Position.find(@position_id)

            Decidim::Volunteering::Offers::Positions::Admin::BulkDeletePositionFromOfferApplications.call(offer, current_user, @position, @application_ids) do
              on(:ok) do
                flash[:notice] = I18n.t("decidim.volunteering.offers.user_applications.delete_position_success")
                redirect_to offer_accepted_volunteers_path(offer_id: offer.id, q: filter_params)
              end

              on(:invalid) do |error_code|
                flash[:alert] = case error_code
                                when :application_not_found
                                  I18n.t("decidim.volunteering.offers.user_applications.application_not_found")
                                when :position_not_found
                                  I18n.t("decidim.volunteering.offers.user_applications.position_not_found")
                                else
                                  I18n.t("decidim.volunteering.offers.user_applications.delete_position_cannot")
                                end
                redirect_to offer_accepted_volunteers_path(offer_id: offer.id, q: filter_params)
              end
            end
          end

          def export_accepted_volunteers
            enforce_permission_to(:manage, :accepted_volunteers, offer:)

            # Build filter params similarly to individual applications, but support both direct and nested filter params
            filter_params_for_export = if params[:export_type] == "filtered"
                                         extracted = params.fetch(:q, {}).permit(offer_position: [], offer_tags: [])
                                         # Merge direct params if present (offer_position/offer_tags at root level)
                                         direct_positions = Array(params[:offer_position] || params[:"offer_position[]"]).compact_blank
                                         direct_tags = Array(params[:offer_tags] || params[:"offer_tags[]"]).compact_blank

                                         extracted[:offer_position] ||= []
                                         extracted[:offer_tags] ||= []
                                         extracted[:offer_position] = Array(extracted[:offer_position]) + direct_positions
                                         extracted[:offer_tags] = Array(extracted[:offer_tags]) + direct_tags

                                         # Deduplicate and sanitize
                                         {
                                           offer_position: extracted[:offer_position].map(&:to_s).reject(&:blank?).uniq,
                                           offer_tags: extracted[:offer_tags].map(&:to_s).reject(&:blank?).uniq
                                         }
                                       else
                                         {}
                                       end

            filtered_collection_for_export = if params[:export_type] == "filtered"
                                               Decidim::Volunteering::Offers::Admin::AcceptedVolunteers.new(offer, filter_params_for_export).query
                                             else
                                               nil
                                             end

            form = ExportAcceptedVolunteersForm.from_params(
              export_type: params[:export_type],
              format: params[:format]&.downcase,
              selected_ids: params[:selected_ids],
              filtered_collection: filtered_collection_for_export
            )

            ExportAcceptedVolunteers.call(offer, form) do
              on(:ok) do |export_data|
                send_data export_data[:content],
                          filename: export_data[:filename],
                          type: export_data[:content_type],
                          disposition: "attachment"
              end

              on(:no_data) do
                flash[:alert] = t("no_data", scope: "decidim.volunteering.admin.accepted_volunteers.export")
                redirect_back(fallback_location: offer_accepted_volunteers_path(offer))
              end

              on(:error) do
                flash[:alert] = t("error", scope: "decidim.volunteering.admin.accepted_volunteers.export")
                redirect_back(fallback_location: offer_accepted_volunteers_path(offer))
              end

              on(:invalid) do
                flash[:alert] = t("invalid", scope: "decidim.volunteering.admin.accepted_volunteers.export")
                redirect_back(fallback_location: offer_accepted_volunteers_path(offer))
              end
            end
          end

          private

          def base_query
            collection
          end

          def collection
            @collection ||= Decidim::Volunteering::Offers::Admin::AcceptedVolunteers.new(offer, filter_params).query
          end

          def resolve_ids_for_bulk
            if params[:apply_to_all] == "true"
              Decidim::Volunteering::Offers::Admin::AcceptedVolunteers.new(offer, filter_params).query.pluck(:id).map(&:to_s)
            else
              params[:ids]
            end
          end

          def filter_params
            # Accept both nested filter[offer_tags][] and direct offer_tags[] from URL
            extracted = params.fetch(:q, {}).permit(offer_position: [], offer_tags: [])
            direct_positions = Array(params[:offer_position] || params[:"offer_position[]"]).compact_blank
            direct_tags = Array(params[:offer_tags] || params[:"offer_tags[]"]).compact_blank

            extracted[:offer_position] ||= []
            extracted[:offer_tags] ||= []
            extracted[:offer_position] = Array(extracted[:offer_position]) + direct_positions
            extracted[:offer_tags] = Array(extracted[:offer_tags]) + direct_tags

            {
              offer_position: extracted[:offer_position].map(&:to_s).reject(&:blank?).uniq,
              offer_tags: extracted[:offer_tags].map(&:to_s).reject(&:blank?).uniq
            }
          end

          def positions_options
            Decidim::Volunteering::Position.where(decidim_volunteering_offer_id: offer.id).map do |position|
              [translated_attribute(position.title), position.id]
            end
          end

          def tags_options
            Decidim::Volunteering::Offers::OfferTag.where(decidim_volunteering_offer_id: @offer.id).map do |tag|
              [tag.name, tag.id]
            end
          end

          def task_teams_for_accepted_volunteer(accepted_volunteer)
            members = Decidim::Volunteering::Offers::OfferTaskTeamMember.where(application: accepted_volunteer)
            members.map(&:offer_task_team).select { |team| team.decidim_volunteering_offer_id == offer.id }
          end

          def positions_for_accepted_volunteer(accepted_volunteer)
            application = Decidim::Volunteering::Offers::OfferApplication.find_by(
              decidim_user_id: accepted_volunteer.user.id,
              decidim_volunteering_offer_id: accepted_volunteer.offer.id
            )
            application.positions
          end

          def acceptance_date(accepted_volunteer)
            accepted_status = accepted_volunteer.status_history.find { |status| status["status"] == "accepted" }
            Time.zone.parse(accepted_status["changed_at"]) if accepted_status
          end

          def work_card(accepted_volunteer)
            # Get only non-withdrawn work cards
            Decidim::Volunteering::WorkCard.not_withdrawn.find_by(decidim_volunteering_offer_id: offer.id, application: accepted_volunteer)
          end

          def work_card_exists?(accepted_volunteer)
            # Check only non-withdrawn work cards
            Decidim::Volunteering::WorkCard.not_withdrawn.exists?(decidim_volunteering_offer_id: offer.id, application: accepted_volunteer)
          end

          def has_offer_events?(accepted_volunteer)
            @offer_events = Decidim::Volunteering::Offers::OfferEventBlockRegistration
                              .joins(:offer_application)
                              .joins(offer_event_block: { offer_event: :offer })
                              .where(decidim_volunteering_offer_applications: { decidim_user_id: accepted_volunteer.user.id })
                              .where(decidim_volunteering_offers: { id: accepted_volunteer.offer.id })
                              .where(withdrawal_at: nil) # Only active registrations
                              .includes(offer_event_block: { offer_event: :offer })
            @offer_events.any?
          end

          def positions_select_options
            Decidim::Volunteering::Position.where(decidim_volunteering_offer_id: @offer.id).map do |position|
              [translated_attribute(position.title), position.id]
            end
          end

          def get_tags
            Decidim::Volunteering::Offers::OfferTag.where(decidim_volunteering_offer_id: @offer.id)
          end

          def applied_filter?
            params.dig(:q, :offer_position).present? || params.dig(:q, :offer_tags)&.compact_blank.present?
          end
        end
      end
    end
  end
end
