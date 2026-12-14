# frozen_string_literal: true

module Decidim
  module Volunteering
    module Forms
      # Shared concern for updating questionnaire questions
      # Handles both simple cases (surveys) and complex cases (revision offers with ID mismatches)
      module QuestionnaireQuestionsUpdater
        extend ActiveSupport::Concern

        # Update questionnaire questions with position-based matching
        # This handles both simple updates and complex cases where IDs differ (e.g., revision offers)
        # @param form_questionnaire [Object] Form object containing questions to update
        # @param questionnaire [Decidim::Forms::Questionnaire] Target questionnaire to update
        # @param use_position_matching [Boolean] If true, match by position instead of ID (for revision offers)
        def update_questionnaire_questions(form_questionnaire, questionnaire, use_position_matching: false)
          if use_position_matching
            update_questionnaire_questions_by_position(form_questionnaire, questionnaire)
          else
            update_questionnaire_questions_by_id(form_questionnaire, questionnaire)
          end
        end

        private

        # Position-based matching - for revision offers where IDs don't match
        def update_questionnaire_questions_by_position(form_questionnaire, questionnaire)

          existing_questions = questionnaire.questions.order(:position).to_a

          # Filter out deleted questions and sort by position
          active_form_questions = form_questionnaire.questions.reject(&:deleted?).sort_by(&:position)

          # Delete questions that are beyond the form's question count
          # When user deletes a question in UI, frontend doesn't send it - we need to clean up excess DB questions
          existing_questions.each do |db_question|
            if db_question.position >= active_form_questions.size
              # Manually delete all question_extended records to avoid foreign key issues
              Decidim::Forms::Extended::QuestionExtended.where(decidim_forms_question_id: db_question.id).destroy_all
              db_question.destroy!
            end
          end

          # Reload to get fresh state after deletions
          existing_questions = questionnaire.questions.order(:position).to_a

          # Update or create questions based on form data
          active_form_questions.each_with_index do |form_question, idx|
            update_questionnaire_question_by_position(form_question, idx, existing_questions, questionnaire)
          end
          
        end

        # ID-based matching - for simple cases like surveys
        def update_questionnaire_questions_by_id(form_questionnaire, questionnaire)
          form_questionnaire.questions.each do |form_question|
            update_questionnaire_question_by_id(form_question, questionnaire)
          end
        end

        # Update single question using position-based matching
        def update_questionnaire_question_by_position(form_question, position, existing_questions, questionnaire)
          db_question = existing_questions[position]

          question_attributes = build_question_attributes(form_question, position)

          if db_question
            db_question.update!(question_attributes)
            question = db_question
          else
            question = questionnaire.questions.create!(question_attributes)
          end

          update_question_extended(form_question, question)
          update_question_nested_associations(form_question, question)
        end

        # Update single question using ID-based matching (classic approach)
        def update_questionnaire_question_by_id(form_question, questionnaire)
          question_attributes = build_question_attributes(form_question, form_question.position)

          update_nested_model(form_question, question_attributes, questionnaire.questions) do |question|
            update_question_extended(form_question, question)

            # Update answer options
            form_question.response_options.each do |form_answer_option|
              answer_option_attributes = {
                body: form_answer_option.body,
                free_text: form_answer_option.free_text
              }
              update_nested_model(form_answer_option, answer_option_attributes, question.response_options)
            end

            # Update display conditions
            form_question.display_conditions.each do |form_display_condition|
              next if form_display_condition.deleted? && form_display_condition.id.blank?

              type = form_display_condition.condition_type
              display_condition_attributes = {
                condition_question: form_display_condition.condition_question,
                condition_type: form_display_condition.condition_type,
                condition_value: type == "match" ? form_display_condition.condition_value : nil,
                response_option: %w(equal not_equal).include?(type) ? form_display_condition.response_option : nil,
                mandatory: form_display_condition.mandatory
              }
              update_nested_model(form_display_condition, display_condition_attributes, question.display_conditions)
            end

            # Update matrix rows
            form_question.matrix_rows_by_position.each_with_index do |form_matrix_row, idx|
              matrix_row_attributes = {
                body: form_matrix_row.body,
                position: form_matrix_row.position || idx
              }
              update_nested_model(form_matrix_row, matrix_row_attributes, question.matrix_rows)
            end
          end
        end

        # Build question attributes from form
        def build_question_attributes(form_question, position)
          max_characters = form_question.question_type == "long_response" ? 2000 : 300

          {
            body: form_question.body,
            description: form_question.description,
            position: position,
            mandatory: form_question.mandatory,
            question_type: form_question.question_type,
            max_choices: form_question.max_choices,
            max_characters: max_characters
          }
        end

        # Update question nested associations (answer options, display conditions, matrix rows)
        # Used in position-based matching
        def update_question_nested_associations(form_question, question)
          # Answer options - match by index to handle revision ID mismatches
          existing_answer_options = question.response_options.order(:id).to_a

          form_question.response_options.each_with_index do |form_answer_option, index|
            answer_option_attributes = {
              body: form_answer_option.body,
              free_text: form_answer_option.free_text
            }
            update_answer_option_by_position(form_answer_option, answer_option_attributes, question, existing_answer_options, index)
          end

          # Remove extra answer options if form has fewer than before
          if form_question.response_options.size < existing_answer_options.size
            existing_answer_options[form_question.response_options.size..-1].each(&:destroy!)
          end

          # Display conditions
          form_question.display_conditions.each do |form_display_condition|
            next if form_display_condition.deleted? && form_display_condition.id.blank?

            type = form_display_condition.condition_type
            display_condition_attributes = {
              condition_question: form_display_condition.condition_question,
              condition_type: form_display_condition.condition_type,
              condition_value: type == "match" ? form_display_condition.condition_value : nil,
              response_option: %w(equal not_equal).include?(type) ? form_display_condition.response_option : nil,
              mandatory: form_display_condition.mandatory
            }
            update_nested_model(form_display_condition, display_condition_attributes, question.display_conditions)
          end

          # Matrix rows
          form_question.matrix_rows_by_position.each_with_index do |form_matrix_row, idx|
            matrix_row_attributes = {
              body: form_matrix_row.body,
              position: form_matrix_row.position || idx
            }
            update_nested_model(form_matrix_row, matrix_row_attributes, question.matrix_rows)
          end
        end

        # Update question extended attributes
        def update_question_extended(form_question, question)
          return unless form_question.respond_to?(:question_extended) && form_question.question_extended

          if question.question_extended.present?
            attributes = {
              min_characters: form_question.question_extended.min_characters
            }
            question.question_extended.update!(attributes)
          else
            attributes = {
              min_characters: 0
            }
            question.create_question_extended!(attributes)
          end
        end

        # Update answer option by position (for revision offers)
        def update_answer_option_by_position(form_answer_option, attributes, question, existing_answer_options, position)
          existing_option = existing_answer_options[position]

          if form_answer_option.deleted?
            existing_option&.destroy!
          elsif existing_option
            existing_option.update!(attributes)
          else
            question.response_options.create!(attributes)
          end
        end

        # Generic method to update nested models (used in ID-based approach)
        def update_nested_model(form, attributes, parent_association)
          record = parent_association.find_by(id: form.id) || parent_association.build(attributes)

          yield record if block_given?

          if record.persisted?
            if form.deleted?
              record.destroy!
            else
              record.update!(attributes)
            end
          else
            record.save!
          end
        end
      end
    end
  end
end
