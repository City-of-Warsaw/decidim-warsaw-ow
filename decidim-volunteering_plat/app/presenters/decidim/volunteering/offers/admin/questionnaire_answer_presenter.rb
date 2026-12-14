# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class QuestionnaireAnswerPresenter < Decidim::Forms::Admin::QuestionnaireResponsePresenter

          def body
            return response.body if response.body.present?
            return attachments if response.attachments.any?
            return "-" if response.choices.empty?

            choices = response.choices.map do |choice|
              {
                response_option_body: choice.try(:response_option).try(:translated_body),
                choice_body: body_or_custom_body(choice)
              }
            end

            return render_body_for(choices.first) if response.question.question_type == "single_option"

            content_tag(:ul) do
              safe_join(choices.map { |c| choice(c) })
            end
          end

          def pretty_attachment(attachment)
            # rubocop:disable Style/StringConcatenation
            content_tag :li do
              link_to(attachment.url, target: "_blank", rel: "noopener noreferrer", class: "ow-link") do
                content_tag(:span) do
                  translated_attribute(attachment.title).presence || attachment.file.filename.sanitized.presence ||
                    I18n.t("download_attachment", scope: "decidim.forms.questionnaire_answer_presenter")
                end + " " + content_tag(:small) do
                  number_to_human_size(attachment.file_size)
                end
              end
            end
            # rubocop:enable Style/StringConcatenation
          end
        end
      end
    end
  end
end
