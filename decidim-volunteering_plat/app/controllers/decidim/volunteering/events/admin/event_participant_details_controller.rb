# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class EventParticipantDetailsController < Decidim::Volunteering::Events::Admin::ApplicationController
          layout "decidim/admin/events"

          include EventsBreadcrumbs

          helper_method :event, :participant, :answer_for_question

          def show
            enforce_permission_to :enter, :volunteering_events
            @event = Decidim::Volunteering::Event.find(params[:id])
            @participant = Decidim::Volunteering::Events::EventApplication.find(params[:participant_id])
          end

          private

          def event
            @event ||= Decidim::Volunteering::Event.find(params[:id])
          end

          def participant
            @participant ||= Decidim::Volunteering::Events::EventApplication.find(params[:participant_id])
          end

          def answer_for_question(question)
            answer = Decidim::Forms::Answer.where(decidim_user_id: participant.user.id)
                                           .where(decidim_questionnaire_id: event.questionnaire.id)
                                           .find_by(decidim_question_id: question.id)
            
            return "" unless answer

            case question.question_type
            when "short_answer", "long_answer"
              answer.body
            when "files"
              if answer.attachments.any?
                render_attachments_html(answer.attachments)
              else
                ""
              end
            else
              # Handle choice-based questions (single_option, multiple_option)
              choices = Decidim::Forms::AnswerChoice.where(decidim_answer_id: answer.id)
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
        end
      end
    end
  end
end
