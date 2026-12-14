# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class UserApplicationsController < ApplicationController
        include FilterResource
        include FilterableResource
        include Decidim::Volunteering::Accounts::UserApplicationsSortable
        helper Decidim::Volunteering::Accounts::SidebarHelper

        helper_method :application, :title, :application_status_history, :organizer_praise_available?, :answer_for_question,
                      :language_data_for_volunteer

        def individuals
          enforce_permission_to(:enter, :user_applications)
          @title ||= t("page_title", scope: "decidim.volunteering.offers.user_applications")
          @query ||= Decidim::Volunteering::Accounts::UserApplicationsIndividual.new(filter_params, current_user)
          @applications ||= applications
          @all_applications_count = individual_applications_awaiting_count + individual_applications_accepted_count + individual_applications_rejected_count + individual_applications_resignation_count + individual_applications_in_recruitment_count
          @individuals_count = individual_applications_count
          @groups_count = group_applications_count
          @awaiting_count = individual_applications_awaiting_count
          @accepted_count = individual_applications_accepted_count
          @rejected_count = individual_applications_rejected_count
          @resignation_count = individual_applications_resignation_count
          @in_recruitment_count = individual_applications_in_recruitment_count
          @completed_count = individual_applications_completed_count
        end

        def groups
          enforce_permission_to(:enter, :user_applications)
          @title ||= t("page_title", scope: "decidim.volunteering.offers.user_applications")
          @query ||= Decidim::Volunteering::Accounts::UserApplicationsGroups.new(filter_params, current_user)
          @applications ||= applications
          @all_applications_count = group_applications_awaiting_count + group_applications_accepted_count + group_applications_rejected_count + group_applications_resignation_count + group_applications_in_recruitment_count
          @individuals_count = individual_applications_count
          @groups_count = group_applications_count
          @awaiting_count = group_applications_awaiting_count
          @accepted_count = group_applications_accepted_count
          @rejected_count = group_applications_rejected_count
          @resignation_count = group_applications_resignation_count
          @in_recruitment_count = group_applications_in_recruitment_count
        end

        def details
          @title ||= t("page_title", scope: "decidim.volunteering.offers.user_applications")
          enforce_permission_to :view, :user_application, application:
        end

        def available_events
          @title ||= t("page_title", scope: "decidim.volunteering.offers.user_applications")
          enforce_permission_to(:view, :user_application, application:)
          @available_events = Decidim::Volunteering::Accounts::AvailableEventsQuery.new(application).query
        end

        def messages
          @title ||= t("page_title", scope: "decidim.volunteering.offers.user_applications")
          enforce_permission_to :view, :user_application, application:
        end

        def task_forces
          @title ||= t("page_title", scope: "decidim.volunteering.offers.user_applications")
          enforce_permission_to :view, :user_application, application:
        end

        def positions
          @title ||= t("page_title", scope: "decidim.volunteering.offers.user_applications")
          enforce_permission_to :view, :user_application, application:
        end

        def surveys
          @title ||= t("page_title", scope: "decidim.volunteering.offers.user_applications")
          enforce_permission_to :view, :user_application, application:
        end

        def resign
          enforce_permission_to(:resign, :user_application, application:)
          Decidim::Volunteering::Offers::WithdrawOfferApplication.call(application) do
            on(:ok) do
              notify_after_resignation(application)
              redirect_to details_individual_user_applications_path(application_id: application.id),
                          notice: t("application_resigned", scope: "decidim.volunteering.offers.user_applications")
            end
          end
        end

        private

        def application
          return nil unless params[:application_id]
          return nil unless current_user

          app = Decidim::Volunteering::Offers::OfferApplication.find_by(
            id: params[:application_id],
            decidim_user_id: current_user.id
          )
          @application ||= app
        end

        def applications
          order(@query.query)
        end

        def application_status_history
          application.status_history.sort_by { |history| history["changed_at"] }.reverse
        end

        def individual_applications_count
          current_user.applications.select { |application| application.application_type == "individual" }.count
        end

        def individual_applications_awaiting_count
          current_user.applications.select { |application| application.application_type == "individual" && application.application_status == "awaiting" }.count
        end

        def individual_applications_accepted_count
          current_user.applications.select { |application| application.application_type == "individual" && application.application_status == "accepted" }.count
        end

        def individual_applications_completed_count
          current_user.applications.select { |application| application.application_type == "individual" && application.completed? }.count
        end

        def individual_applications_rejected_count
          current_user.applications.select { |application| application.application_type == "individual" && application.application_status == "rejected" }.count
        end

        def individual_applications_resignation_count
          current_user.applications.select { |application| application.application_type == "individual" && application.application_status == "resignation" }.count
        end

        def individual_applications_in_recruitment_count
          current_user.applications.select { |application| application.application_type == "individual" && application.application_status == "in_recruitment" }.count
        end

        def group_applications_count
          current_user.applications.select do |application|
            application.application_type == "employees_groups" || application.application_type == "scholar_groups" || application.application_type == "family_groups"
          end.count
        end

        def group_applications_awaiting_count
          current_user.applications.select do |application|
            (application.application_type == "employees_groups" || application.application_type == "scholar_groups" || application.application_type == "family_groups") && application.application_status == "awaiting"
          end.count
        end

        def group_applications_accepted_count
          current_user.applications.select do |application|
            (application.application_type == "employees_groups" || application.application_type == "scholar_groups" || application.application_type == "family_groups") && application.application_status == "accepted"
          end.count
        end

        def group_applications_rejected_count
          current_user.applications.select do |application|
            (application.application_type == "employees_groups" || application.application_type == "scholar_groups" || application.application_type == "family_groups") && application.application_status == "rejected"
          end.count
        end

        def group_applications_resignation_count
          current_user.applications.select do |application|
            (application.application_type == "employees_groups" || application.application_type == "scholar_groups" || application.application_type == "family_groups") && application.application_status == "resignation"
          end.count
        end

        def group_applications_in_recruitment_count
          current_user.applications.select do |application|
            (application.application_type == "employees_groups" || application.application_type == "scholar_groups" || application.application_type == "family_groups") && application.application_status == "in_recruitment"
          end.count
        end

        def organizer_praise_available?
          return false unless application

          application.application_status == "accepted" && application.offer.organizer_praises.where(user: current_user).blank?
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

        def language_data_for_volunteer
          application.languages.map do |language|
            {
              language: language.language.language,
              proficiency_level: language.language_proficiency_level.level.downcase
            }
          end
        end

        def notify_after_resignation(application)
          @affected_users = application.offer.institution.organizers.map(&:user).uniq
          # IMPORTANT: Use offer as resource (not application) to avoid cascade deletion
          # when the application is deleted. Store application data in extra hash.
          Decidim::EventsManager.publish(
            event: "decidim.events.volunteering.offers.resignation_notify",
            event_class: Decidim::Volunteering::Offers::Admin::Offers::OfferResignationNotifyEvent,
            resource: application.offer,
            affected_users: @affected_users,
            extra: {
              offer_title: application.offer.title,
              offer_id: application.offer.id,
              application_id: application.id,
              user_name: application.user.name
            },
            force_send: true
          )
        end

        def default_filter_params
          {
            application_status: nil
          }
        end
      end
    end
  end
end
