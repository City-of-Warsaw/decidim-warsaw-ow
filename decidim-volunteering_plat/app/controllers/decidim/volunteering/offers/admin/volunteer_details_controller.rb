# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class VolunteerDetailsController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::VolunteeringPlat::DataFormattingHelper
          include Decidim::Volunteering::PdfExportTitleHelper
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          layout "decidim/admin/offers/offer"

          helper_method :task_teams, :language_data_for_volunteer, :answer_for_question, :task_teams_options, :positions_options, :tags_options, :application_statuses_options, :scope

          # Volunteer personal data: only the offer's organization (and administrators) may read or change it.
          before_action :enforce_volunteer_access
          before_action :set_breadcrumbs
          before_action :check_offer_modifiable, only: [:create_volunteer_note, :update_volunteer_note, :update_volunteer_data]

          def volunteer_details
            @volunteer = volunteer
            @task_teams = task_teams
            @affiliation_form = Decidim::Volunteering::Offers::Admin::OfferApplicationAffiliationForm.from_model(volunteer)

            @volunteer_note = Decidim::Volunteering::Offers::OfferApplicationNote.find_by(decidim_volunteering_offer_application_id: volunteer.id)
            @note_form = if @volunteer_note.present?
                           form(Decidim::Volunteering::Offers::Admin::OfferApplicationNoteForm).from_model(@volunteer_note)
                         else
                           form(Decidim::Volunteering::Offers::Admin::OfferApplicationNoteForm).instance
                         end
          end

          def create_volunteer_note
            @form = Decidim::Volunteering::Offers::Admin::OfferApplicationNoteForm.from_params(params)

            Decidim::Volunteering::Offers::Admin::CreateOfferApplicationNote.call(volunteer, @form) do
              on(:ok) do |result|
                flash[:notice] = I18n.t("decidim.volunteering.admin.accepted_volunteers.volunteer_details.note_update.success")
                @return_path = request.path.include?("individual_applications") ? volunteer_details_offer_individual_application_path(offer_id: offer.id, id: result.application.id) : volunteer_details_offer_accepted_volunteer_path(offer_id: offer.id, id: result.application.id)
                redirect_to @return_path
              end

              on(:invalid) do |result|
                flash[:alert] = I18n.t("decidim.volunteering.admin.accepted_volunteers.volunteer_details.note_update.error")
                @return_path = request.path.include?("individual_applications") ? volunteer_details_offer_individual_application_path(offer_id: offer.id, id: result.application.id) : volunteer_details_offer_accepted_volunteer_path(offer_id: offer.id, id: result.application.id)
                redirect_to @return_path
              end
            end
          end

          def update_volunteer_note
            # Only a note of the application in the address, never one of another offer (WUM-2828).
            @volunteer_note = volunteer.notes.find(params[:note_id])
            @form = Decidim::Volunteering::Offers::Admin::OfferApplicationNoteForm.from_params(params)

            Decidim::Volunteering::Offers::Admin::UpdateOfferApplicationNote.call(@volunteer_note, @form) do
              on(:ok) do |result|
                flash[:notice] = I18n.t("decidim.volunteering.admin.accepted_volunteers.volunteer_details.note_update.success")
                @return_path = request.path.include?("individual_applications") ? volunteer_details_offer_individual_application_path(offer_id: offer.id, id: result.application.id) : volunteer_details_offer_accepted_volunteer_path(offer_id: offer.id, id: result.application.id)
                redirect_to @return_path
              end

              on(:invalid) do |result|
                flash[:alert] = I18n.t("decidim.volunteering.admin.accepted_volunteers.volunteer_details.note_update.error")
                @return_path = request.path.include?("individual_applications") ? volunteer_details_offer_individual_application_path(offer_id: offer.id, id: result.application.id) : volunteer_details_offer_accepted_volunteer_path(offer_id: offer.id, id: result.application.id)
                redirect_to @return_path
              end
            end
          end

          def update_volunteer_data
            @affiliation_form = Decidim::Volunteering::Offers::Admin::OfferApplicationAffiliationForm.from_params(params)
            Decidim::Volunteering::Offers::Admin::UpdateOfferApplicationAffiliation.call(volunteer, @affiliation_form) do
              on(:ok) do |result|
                flash[:notice] = I18n.t("decidim.volunteering.admin.accepted_volunteers.volunteer_details.data_update.success")
                @return_path = request.path.include?("individual_applications") ? volunteer_details_offer_individual_application_path(offer_id: offer.id, id: result.id) : volunteer_details_offer_accepted_volunteer_path(offer_id: offer.id, id: result.id)
                redirect_to @return_path
              end

              on(:invalid) do |result, form|
                error_messages = form.errors.full_messages.join(", ")
                flash[:alert] = error_messages.present? ? error_messages : I18n.t("decidim.volunteering.admin.accepted_volunteers.volunteer_details.data_update.error")
                application_id = result&.id || volunteer.id
                @return_path = request.path.include?("individual_applications") ? volunteer_details_offer_individual_application_path(offer_id: offer.id, id: application_id) : volunteer_details_offer_accepted_volunteer_path(offer_id: offer.id, id: application_id)
                redirect_to @return_path
              end
            end
          end

          def export_volunteer_data
            
            volunteer_app = volunteer
            
            # Prepare headers
            headers = [
              I18n.t("first_name", scope: "decidim.volunteering.admin.accepted_volunteers.volunteer_details"),
              I18n.t("last_name", scope: "decidim.volunteering.admin.accepted_volunteers.volunteer_details"),
              I18n.t("email", scope: "decidim.volunteering.admin.accepted_volunteers.volunteer_details"),
              I18n.t("phone_number", scope: "decidim.volunteering.admin.accepted_volunteers.volunteer_details"),
              I18n.t("birth_date", scope: "decidim.volunteering.admin.accepted_volunteers.volunteer_details"),
              I18n.t("pesel", scope: "decidim.volunteering.admin.accepted_volunteers.volunteer_details"),
              I18n.t("residential_address", scope: "decidim.volunteering.admin.accepted_volunteers.volunteer_details"),
              I18n.t("language_knowledge", scope: "decidim.volunteering.admin.accepted_volunteers.volunteer_details"),
              I18n.t("positions", scope: "decidim.volunteering.admin.accepted_volunteers.volunteer_details"),
              I18n.t("task_teams", scope: "decidim.volunteering.admin.accepted_volunteers.volunteer_details"),
              I18n.t("tags", scope: "decidim.volunteering.admin.accepted_volunteers.volunteer_details")
            ]

            # Prepare data row
            address = [
              volunteer_app.street_name,
              volunteer_app.building_no,
              volunteer_app.apartment_no.present? ? "/#{volunteer_app.apartment_no}" : "",
              volunteer_app.postal_code,
              volunteer_app.city
            ].reject(&:blank?).join(" ")

            languages = volunteer_app.languages.map do |lang|
              language_name = I18n.t("languages.#{lang.language.language}", default: lang.language.language)
              proficiency_name = I18n.t("language_levels.#{lang.language_proficiency_level.level}", default: lang.language_proficiency_level.level)
              "#{language_name} - #{proficiency_name}"
            end.join(", ")

            positions = volunteer_app.positions.map { |pos| translated_attribute(pos.title) }.join(", ")
            teams = task_teams.map(&:name).join(", ")
            tags = volunteer_app.offer_tags.map(&:name).join(", ")

            # Format phone number based on context - add +48 prefix for recruitment
            formatted_phone = scope == "recruitment" ? 
                              format_phone_number_for_export(volunteer_app.phone_number) : 
                              volunteer_app.phone_number

            data = [[
              volunteer_app.first_name,
              volunteer_app.last_name,
              volunteer_app.email,
              formatted_phone,
              volunteer_app.birth_date,
              volunteer_app.pesel,
              address,
              languages,
              positions,
              teams,
              tags
            ]]

            # Generate export
            format = params[:format] || 'csv'
            filename = "#{volunteer_app.first_name}_#{volunteer_app.last_name}_#{Date.current.strftime('%Y%m%d')}"
            
            # Define which columns should be treated as text (to preserve leading zeros)
            # Indexes: 3=phone_number, 5=pesel, 6=address (for postal codes)
            text_columns = [3, 5, 6]
            
            # Generate title for PDF export
            title = if format.to_s.downcase == 'pdf'
                      build_volunteer_card_title(
                        application: volunteer_app,
                        offer: offer
                      )
                    end
            
            export_service = Decidim::DataExportService.new(
              data: data,
              headers: headers,
              format: format,
              filename: filename,
              text_columns: text_columns,
              title: title
            )

            exported_data = export_service.call

            send_data exported_data, 
                     type: export_service.content_type,
                     filename: export_service.filename_with_extension,
                     disposition: 'attachment'
          end

          private

          def scope
            @scope ||= request.path.include?("individual_applications") ? "recruitment" : "accepted_volunteers"
          end

          def task_teams_options
            Decidim::Volunteering::Offers::OfferTaskTeam.where(decidim_volunteering_offer_id: offer.id)
          end

          def positions_options
            Decidim::Volunteering::Position.where(decidim_volunteering_offer_id: offer.id)
          end

          def tags_options
            Decidim::Volunteering::Offers::OfferTag.where(decidim_volunteering_offer_id: offer.id)
          end

          def application_statuses_options
            Decidim::Volunteering::Offers::OfferApplication.application_statuses.keys.reject { |s| %w(resignation submitted).include?(s) }.map do |status|
              {
                id: status,
                name: t(status, scope: "decidim.volunteering.offers.user_applications.statuses")
              }
            end
          end

          def task_teams
            members = Decidim::Volunteering::Offers::OfferTaskTeamMember.where(decidim_user_id: volunteer.user.id)
            members.map(&:offer_task_team).select { |team| team.decidim_volunteering_offer_id == volunteer.decidim_volunteering_offer_id }
          end

          # The application must belong to the offer from the URL.
          def volunteer
            @volunteer_application ||= offer.applications.find_by(id: params[:id]) || main_offer.applications.find(params[:id])
          end

          def enforce_volunteer_access
            enforce_permission_to(:read, :individual_applications, offer:)
            return unless %w(create_volunteer_note update_volunteer_note update_volunteer_data).include?(action_name)

            enforce_permission_to(:manage, :accepted_volunteers, offer:)
          end

          def language_data_for_volunteer
            volunteer.languages.map do |language|
              {
                language: language.language.language,
                proficiency_level: language.language_proficiency_level.level.downcase
              }
            end
          end

          def answer_for_question(question)
            answer = Decidim::Forms::Response.where(decidim_user_id: volunteer.user.id)
                                           .where(decidim_questionnaire_id: offer.questionnaire.id)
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
              label: "#{I18n.t("decidim.admin.titles.volunteer_details")}: #{volunteer.user.additional_data.first_name} #{volunteer.user.additional_data.last_name}",
              url: request.path.include?("individual_applications") ? volunteer_details_offer_individual_application_path(offer, volunteer) : volunteer_details_offer_accepted_volunteer_path(offer, volunteer),
              active: true
            }
          end
        end
      end
    end
  end
end
