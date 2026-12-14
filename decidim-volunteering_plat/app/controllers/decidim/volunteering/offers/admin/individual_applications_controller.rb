# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class IndividualApplicationsController < ApplicationController
          include Decidim::FilterResource
          include Decidim::FilterableResource
          include Decidim::Admin::Filterable
          include Decidim::Paginable
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::IndividualApplicationsSortable
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck
          include Decidim::Volunteering::Offers::Admin::OfferApplicationNameSorting

          helper Decidim::Volunteering::Offers::Admin::OfferApplicationsFilteringHelper

          layout "decidim/admin/offers/offer"

          helper_method :user_data_for_application, :language_data_for_application, :positions_select_options, :answer_for_question

          before_action :set_breadcrumbs
          before_action :check_offer_modifiable, only: [
            :bulk_assign_tag, :bulk_delete_tag, :bulk_assign_position, :bulk_delete_position,
            :bulk_change_status, :change_status, :assign_tag, :assign_position,
            :send_message_to_selected, :send_message_to_user
          ]

          def index
            enforce_permission_to(:read, :individual_applications, offer:)
            @applications = paginate(filtered_collection)
            @positions = positions_options
            @tags = get_tags
            @total_count = @applications.total_count
            @has_resignations = @applications.exists?(application_status: "resignation")
          end

          def show
            enforce_permission_to(:read, :individual_application, offer:)
            @application = application
          end

          def base_query
            enforce_permission_to(:read, :individual_applications, offer:)
            collection
          end

          def collection
            enforce_permission_to(:read, :individual_applications, offer:)
            @collection ||= Decidim::Volunteering::Offers::Admin::IndividualApplications.new(offer, filter_params).query
          end

          def bulk_assign_tag
            enforce_permission_to(:manage, :accepted_volunteers, offer:)

            @application_ids = resolve_ids_for_bulk
            @tag_id = params[:tag_id]
            @tag = Decidim::Volunteering::Offers::OfferTag.find(@tag_id)

            Decidim::Volunteering::Offers::Tags::Admin::BulkAssignTagToOfferApplications.call(offer, current_user, @tag, @application_ids) do
              on(:ok) do
                flash[:notice] = I18n.t("decidim.volunteering.offers.user_applications.assign_tag_success")
                redirect_to offer_individual_applications_path(offer_id: offer.id, q: filter_params)
              end
              
              on(:ok_with_skipped) do |tag, skipped_count, assigned_count|
                flash[:warning] = I18n.t("decidim.volunteering.offers.user_applications.assign_tag_success_with_skipped",
                                        assigned: assigned_count, skipped: skipped_count)
                redirect_to offer_individual_applications_path(offer_id: offer.id, q: filter_params)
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
                redirect_to offer_individual_applications_path(offer_id: offer.id, q: filter_params)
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
                redirect_to offer_individual_applications_path(offer_id: offer.id, q: filter_params)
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
                redirect_to offer_individual_applications_path(params[:offer_id], q: filter_params)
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
                redirect_to offer_individual_applications_path(params[:offer_id])
              end
              
              on(:ok_with_skipped) do |applications, skipped_count, assigned_count|
                flash[:warning] = I18n.t("decidim.volunteering.offers.user_applications.assign_position_success_with_skipped",
                                        assigned: assigned_count, skipped: skipped_count)
                redirect_to offer_individual_applications_path(params[:offer_id])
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
                redirect_to offer_individual_applications_path(params[:offer_id])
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
                redirect_to offer_individual_applications_path(params[:offer_id])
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
                redirect_to offer_individual_applications_path(params[:offer_id])
              end
            end
          end

          def bulk_change_status
            enforce_permission_to(:read, :individual_applications, offer:)
            offer_application_ids = resolve_ids_for_bulk
            new_status = params[:application_status]

            if new_status != OfferApplication::ApplicationStatusType::ACCEPTED
              remove_task_teams_memberships(offer_application_ids)
            end

            # Use find_each for memory-efficient batch processing while preserving callbacks
            # Callbacks (track_status_change, set_accepted_at, check_tag) are important for data integrity
            applications = Decidim::Volunteering::Offers::OfferApplication.where(id: offer_application_ids)
            
            applications.find_each do |application|
              previous_status = application.application_status
              application.update(application_status: new_status)
              
              # Notify volunteer about status change
              if previous_status != new_status
                notify_volunteer_status_update(application)
              end
            end

            redirect_back fallback_location: offer_individual_applications_path(params[:offer_id])
          end

          def change_status
            enforce_permission_to(:read, :individual_applications, offer:)
            @status = params[:application_status]
            application = Decidim::Volunteering::Offers::OfferApplication.find(params[:id])

            UpdateIndividualApplicationStatus.call(application, @status, current_user) do
              on(:ok) do
                redirect_back fallback_location: offer_individual_applications_path(params[:offer_id])
              end
            end
          end

          def send_message_to_selected
            enforce_permission_to(:read, :individual_applications, offer:)
            return_url = offer_individual_applications_path(offer)

            if params[:apply_to_all] == "true" && BulkSendMessageRedirectParams.filters_applied?(filter_params)
              redirect_to new_offer_message_path(
                offer,
                BulkSendMessageRedirectParams.for_recruitment(filters: filter_params).merge(
                  tab: :sent,
                  return_to: return_url
                )
              )
              return
            end

            application_ids = resolve_ids_for_bulk || []

            if application_ids.empty?
              flash[:alert] = I18n.t("messages.no_recipients_selected", scope: "decidim.volunteering.offers.admin")
              redirect_back fallback_location: offer_individual_applications_path(params[:offer_id])
              return
            end

            applications = Decidim::Volunteering::Offers::OfferApplication.where(id: application_ids)
            recipient_ids = applications.pluck(:decidim_user_id).join(",")

            redirect_to new_offer_message_path(offer, recipient_ids:, tab: :sent, return_to: return_url)
          end

          def send_message_to_user
            enforce_permission_to(:read, :individual_applications, offer:)
            application = Decidim::Volunteering::Offers::OfferApplication.find(params[:id])
            return_url = offer_individual_applications_path(offer)

            redirect_to new_offer_message_path(offer, recipient_ids: application.decidim_user_id, tab: :sent, return_to: return_url)
          end

          def assign_tag
            enforce_permission_to(:read, :individual_applications, offer:)
            application_id = params[:application_id]
            tag_id = params[:tag_id]
            tag = get_tag(tag_id)

            Decidim::Volunteering::Offers::Tags::Admin::AssignTagToOfferApplication.call(offer, current_user, tag, application_id) do
              on(:ok) do
                flash[:notice] = I18n.t("decidim.volunteering.offers.user_applications.assign_tag_success")
                redirect_to offer_individual_applications_path(params[:offer_id])
              end

              on(:invalid) do
                flash[:alert] = I18n.t("decidim.volunteering.offers.user_applications.assign_tag_cannot")
                redirect_to offer_individual_applications_path(params[:offer_id])
              end
            end
          end

          def assign_position
            enforce_permission_to(:read, :individual_applications, offer:)
            @application_id = params[:application_id]
            @position = Decidim::Volunteering::Position.find(params[:position_id])
            Decidim::Volunteering::Offers::Positions::Admin::AssignPositionToOfferApplication.call(offer, current_user, @position, @application_id) do
              on(:ok) do
                flash[:notice] = I18n.t("decidim.volunteering.offers.user_applications.assign_position_success")
                redirect_to offer_individual_applications_path(params[:offer_id])
              end

              on(:invalid) do
                flash[:alert] = I18n.t("decidim.volunteering.offers.user_applications.assign_position_cannot")
                redirect_to offer_individual_applications_path(params[:offer_id])
              end
            end
          end

          def user_data_for_application(decidim_user_id)
            Decidim::Volunteering::Accounts::UserAdditionalData.find_by(decidim_user_id:)
          end

          def language_data_for_application
            application.languages.map do |language|
              {
                language: language.language.language,
                proficiency_level: language.language_proficiency_level.level.downcase
              }
            end
          end

          def export_applications
            enforce_permission_to(:read, :individual_applications, offer:)

            # Use filter parameters from the request for filtered exports
            filter_params_for_export = if params[:export_type] == "filtered"
                                         params.fetch(:q, {}).permit(:application_status, :offer_position, offer_tags: [])
                                       else
                                         {}
                                       end

            filtered_collection_for_export = if params[:export_type] == "filtered"
                                               Decidim::Volunteering::Offers::Admin::IndividualApplications.new(offer, filter_params_for_export).query
                                             else
                                               filtered_collection
                                             end

            form = ExportIndividualApplicationsForm.from_params(
              export_type: params[:export_type],
              format: params[:format]&.downcase,
              selected_ids: params[:selected_ids],
              filtered_collection: filtered_collection_for_export
            )

            ExportIndividualApplications.call(offer, form) do
              on(:ok) do |export_data|
                send_data export_data[:content],
                          filename: export_data[:filename],
                          type: export_data[:content_type],
                          disposition: "attachment"
              end

              on(:no_data) do
                flash[:alert] = t("no_data", scope: "decidim.volunteering.accounts.individual_applications.export")
                redirect_back(fallback_location: offer_individual_applications_path(offer))
              end

              on(:error) do
                flash[:alert] = t("error", scope: "decidim.volunteering.accounts.individual_applications.export")
                redirect_back(fallback_location: offer_individual_applications_path(offer))
              end

              on(:invalid) do
                flash[:alert] = t("invalid_params", scope: "decidim.volunteering.accounts.individual_applications.export")
                redirect_back(fallback_location: offer_individual_applications_path(offer))
              end
            end
          end

          def offer
            @offer ||= Decidim::Volunteering::Offer.find(params[:offer_id])
          end

          private

          def application
            Decidim::Volunteering::Offers::OfferApplication.find(params[:id])
          end

          def default_offer_application_name_sort
            { attribute: :first_name, direction: :asc }
          end

          def applications
            order(collection)
          end

          def filter_params
            params.fetch(:q, {}).permit(:application_status, :offer_position, offer_tags: [])
          end

          def resolve_ids_for_bulk
            if params[:apply_to_all] == "true"
              filter = params.fetch(:q, {}).permit(:application_status, :offer_position, offer_tags: [])
              Decidim::Volunteering::Offers::Admin::IndividualApplications.new(offer, filter).query.pluck(:id).map(&:to_s)
            else
              params[:ids]
            end
          end

          def positions_options
            Decidim::Volunteering::Position.where(decidim_volunteering_offer_id: @offer.id)
          end

          def positions_select_options
            Decidim::Volunteering::Position.where(decidim_volunteering_offer_id: @offer.id).map do |position|
              [translated_attribute(position.title), position.id]
            end
          end

          def get_tags
            Decidim::Volunteering::Offers::OfferTag.where(decidim_volunteering_offer_id: @offer.id)
          end

          def get_tag(tag_id)
            Decidim::Volunteering::Offers::OfferTag.find(tag_id)
          end

          def answer_for_question(question)
            answer = Decidim::Forms::Response.where(decidim_user_id: application.user.id)
                                           .where(decidim_questionnaire_id: application.offer.questionnaire.id)
                                           .find_by(decidim_question_id: question.id)

            return "" unless answer

            case question.question_type
            when "short_response", "long_response"
              answer.body
            when "files"
              if answer.attachments.any?
                render_attachments_html(answer.attachments)
              else
                ""
              end
            else
              # Handle choice-based questions (single_option, multiple_option)
              choices = Decidim::Forms::ResponseChoice.where(decidim_response_id: answer.id)
              choices.map(&:body).join(", ")
            end
          end

          def render_attachments_html(attachments)
            content = attachments.map do |attachment|
              filename = translated_attribute(attachment.title).presence ||
                         attachment.file.filename.sanitized.presence ||
                         I18n.t("download_attachment", scope: "decidim.forms.questionnaire_answer_presenter", default: "Download file")
              filesize = helpers.number_to_human_size(attachment.file_size)

              # Use Rails blob path for internal ActiveStorage attachments
              blob_url = Rails.application.routes.url_helpers.rails_blob_path(attachment.file, only_path: true)

              # Check if attachment is an image
              if attachment.file.content_type&.start_with?("image/")
                # Display image preview with link
                helpers.content_tag(:div, class: "mb-4") do
                  helpers.content_tag(:div, class: "mb-2") do
                    helpers.link_to(blob_url, class: "ow-link", target: "_blank", data: { "external-link": false }) do
                      "#{filename} (#{filesize})".html_safe
                    end
                  end +
                    helpers.link_to(blob_url, target: "_blank", data: { "external-link": false }) do
                      helpers.image_tag(blob_url, alt: filename, class: "max-w-md border border-gray-300 rounded")
                    end
                end
              else
                # Display download link for non-image files
                helpers.link_to(blob_url, class: "ow-link", target: "_blank", data: { "external-link": false }) do
                  "#{filename} (#{filesize})".html_safe
                end
              end
            end.join("<br>").html_safe

            content
          end

          def set_breadcrumbs
            return unless params[:id].present?

            controller_breadcrumb_items << {
              label: "#{I18n.t("application_form",
                               scope: "decidim.volunteering.offers.user_applications")}: #{application.user.additional_data.first_name} #{application.user.additional_data.last_name}",
              active: true
            }
          end

          def remove_task_teams_memberships(offer_application_ids)
            task_teams = offer.task_teams
                              .joins(:members)
                              .where(members: { application: offer_application_ids }).distinct

            Decidim::Volunteering::Offers::OfferTaskTeamMember
              .where(offer_task_team: task_teams, application: offer_application_ids)
              .destroy_all
          end

          # Notify volunteer about application status change
          def notify_volunteer_status_update(application)
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.volunteer_status_update",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::VolunteerStatusUpdateEvent,
              resource: application,
              affected_users: [application.user],
              extra: {
                offer_id: application.offer.id
              }
            )
          end
        end
      end
    end
  end
end
