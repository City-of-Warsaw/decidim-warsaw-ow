# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Service for exporting single survey answer data
        class SingleSurveyAnswerExportService
          include ActionView::Helpers::TranslationHelper
          include Decidim::TranslatableAttributes

          attr_reader :survey, :session_token, :format, :filename_base

          def initialize(survey, session_token:, format:, filename_base: 'survey_answer')
            @survey = survey
            @session_token = session_token
            @format = format.to_s.downcase
            @filename_base = filename_base
          end

          def call
            export_data = prepare_export_data
            
            Decidim::DataExportService.new(
              data: export_data[:rows],
              headers: export_data[:headers],
              format: format,
              filename: filename_with_timestamp
            ).call
          end

          def content_type
            Decidim::DataExportService.new(
              data: [],
              headers: [],
              format: format,
              filename: filename_base
            ).content_type
          end

          def filename_with_extension
            export_service = Decidim::DataExportService.new(
              data: [],
              headers: [],
              format: format,
              filename: filename_with_timestamp
            )
            export_service.filename_with_extension
          end

          private

          def prepare_export_data
            {
              headers: export_headers,
              rows: export_rows
            }
          end

          def export_headers
            headers = []
            
            # Add basic info headers
            headers << I18n.t("models.offer_survey_answers.fields.participant_number", scope: "decidim.volunteering.admin")
            headers << I18n.t("models.offer_survey_answers.fields.submitted_at", scope: "decidim.volunteering.admin")
            
            if survey.personal?
              headers << I18n.t("models.offer_survey_answers.fields.first_name", scope: "decidim.volunteering.admin")
              headers << I18n.t("models.offer_survey_answers.fields.last_name", scope: "decidim.volunteering.admin")
              headers << I18n.t("models.offer_survey_answers.fields.email", scope: "decidim.volunteering.admin")
            end

            # Add question headers
            survey.questionnaire.questions.each do |question|
              next if question.separator? || question.title_and_description?
              
              question_title = translated_attribute(question.body)
              question_title = sanitize_for_csv(question_title)
              headers << question_title
            end

            headers
          end

          def export_rows
            rows = []
            answers = survey.questionnaire.responses.where(session_token: session_token).includes(:question, :user)
            
            return rows if answers.empty?
            
            # Create single row for this participant
            row = []
            
            # Add basic info
            row << 1  # Participant number (always 1 for single export)
            row << answers.first.created_at.strftime("%d.%m.%Y %H:%M")
            
            if survey.personal?
              user = answers.first.user
              if user&.additional_data
                row << sanitize_for_csv(user.additional_data.first_name || "")
                row << sanitize_for_csv(user.additional_data.last_name || "")
                row << sanitize_for_csv(user.email || "")
              else
                row << ""
                row << ""
                row << ""
              end
            end

            # Add answers for each question
            survey.questionnaire.questions.each do |question|
              next if question.separator? || question.title_and_description?
              
              answer = answers.find { |a| a.decidim_question_id == question.id }
              answer_text = format_answer_for_export(answer, question)
              row << sanitize_for_csv(answer_text)
            end

            rows << row
            rows
          end

          def format_answer_for_export(answer, question)
            return "" unless answer

            case question.question_type
            when "short_response", "long_response"
              answer.body || ""
            when "single_option"
              if answer.choices.any?
                choice = answer.choices.first
                choice.body.present? ? translated_attribute(choice.body) : choice.custom_body
              else
                ""
              end
            when "multiple_option"
              if answer.choices.any?
                answer.choices.map do |choice|
                  choice.body.present? ? translated_attribute(choice.body) : choice.custom_body
                end.join("; ")
              else
                ""
              end
            when "files"
              if answer.attachments.any?
                format_attachments_for_export(answer.attachments)
              else
                ""
              end
            else
              answer.body || ""
            end
          end

          def format_attachments_for_export(attachments)
            attachments.map do |attachment|
              filename = translated_attribute(attachment.title).presence || 
                        attachment.file.filename.sanitized.presence ||
                        I18n.t("download_attachment", scope: "decidim.forms.questionnaire_answer_presenter")
              filesize = ActionController::Base.helpers.number_to_human_size(attachment.file_size)
              "#{filename} #{filesize}"
            end.join("\n")
          end

          def sanitize_for_csv(text)
            return "" if text.blank?
            
            # Remove HTML tags
            text = ActionView::Base.full_sanitizer.sanitize(text.to_s)
            
            # Remove control characters (except tab and space)
            text = text.gsub(/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/, '')
            
            # Replace line breaks with spaces
            text = text.gsub(/\r?\n/, ' ')
            
            # Replace tabs with spaces
            text = text.gsub(/\t/, ' ')
            
            # Collapse multiple spaces into single space
            text = text.gsub(/\s+/, ' ')
            
            # Remove leading and trailing whitespace
            text = text.strip
            
            # Escape quotes by doubling them
            text = text.gsub('"', '""')
            
            # Remove or replace other problematic characters for CSV
            text = text.gsub(/[;|]/, ',')  # Replace semicolons and pipes with commas
            
            text
          end

          def filename_with_timestamp
            participant_info = if survey.personal?
              answers = survey.questionnaire.responses.where(session_token: session_token).includes(:user).first
              if answers&.user&.additional_data
                "_#{answers.user.additional_data.first_name}_#{answers.user.additional_data.last_name}".gsub(/[^a-zA-Z0-9_]/, '')
              else
                "_#{session_token[0..7]}"
              end
            else
              "_#{session_token[0..7]}"
            end
            
            "#{filename_base}#{participant_info}_#{Time.current.strftime('%Y%m%d_%H%M%S')}"
          end

          def self.sanitize_filename(name)
            # Get survey title in Polish or English as fallback
            title = case name
                   when Hash
                     name['pl'] || name['en'] || name.values.first
                   else
                     name.to_s
                   end
            
            # Remove HTML tags and normalize
            title = title.gsub(/<[^>]*>/, '').strip
            
            # Replace forbidden characters for file names
            title.gsub(/[^\w\s-]/, '')
                 .gsub(/\s+/, '_')
                 .gsub(/-+/, '-')
                 .gsub(/_+/, '_')
                 .gsub(/^[_-]+|[_-]+$/, '')
                 .downcase
          end
        end
      end
    end
  end
end
