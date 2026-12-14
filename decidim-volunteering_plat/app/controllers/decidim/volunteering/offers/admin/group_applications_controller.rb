# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class GroupApplicationsController < ApplicationController

          include GroupApplicationsFilterable
          include Decidim::Volunteering::Offers::Admin::AdminOffer

          layout "decidim/admin/offers/offer"

          helper_method :application, :answer_for_question

          def index
            enforce_permission_to(:read, :group_applications, offer:)

            @applications = filtered_collection
          end

          def show
            enforce_permission_to(:read, :group_application, application:, offer:)

            Decidim::Volunteering::Offers::Admin::UpdateOfferApplicationStatus.call(application, current_user) do
              on(:invalid) do
                flash.now[:alert] = I18n.t("decidim.admin.volunteering.offers.group_applications.show.status_update_error")
              end
            end
          end

          private

          def application
            @application ||= offer.applications.find(params[:id])
          end

          def collection
            @collection ||= offer.applications
          end

          def answer_for_question(question)
            # Find the answer based on application type (user or group)
            answer = if application.user
                       Decidim::Forms::Response.where(decidim_user_id: application.user.id)
                                             .where(decidim_questionnaire_id: application.offer.questionnaire.id)
                                             .find_by(decidim_question_id: question.id)
                     else
                       # Optimize N+1 query - fetch all answers at once
                       answers = Decidim::Volunteering::Offers::OfferApplicationAnswer.where(decidim_volunteering_offer_applications_id: application.id)
                       answer_ids = answers.pluck(:decidim_forms_answer_id)
                       Decidim::Forms::Response.where(id: answer_ids)
                                             .find_by(decidim_question_id: question.id)
                     end
            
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
        end
      end
    end
  end
end
