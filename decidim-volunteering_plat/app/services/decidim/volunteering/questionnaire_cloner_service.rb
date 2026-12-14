# frozen_string_literal: true

module Decidim
  module Volunteering
    # Service responsible for cloning questionnaires with all related records
    # (questions, answer options, display conditions, matrix rows, and question_extended)
    # This consolidates duplicated questionnaire cloning logic from multiple commands
    class QuestionnaireClonerService
      # Creates a new instance of the service
      #
      # @param source_questionnaire [Decidim::Forms::Questionnaire] The questionnaire to clone
      # @param target_resource [Object] The resource that will own the cloned questionnaire (e.g., Offer or Questionnaire)
      # @param options [Hash] Additional options for cloning
      # @option options [Boolean] :published (true) Whether the cloned questionnaire should be published
      # @option options [Boolean] :copy_metadata (true) Whether to copy title, description, tos
      # @option options [Boolean] :skip_questionnaire_creation (false) Whether to skip creating new questionnaire (use target_resource as questionnaire)
      def initialize(source_questionnaire, target_resource, options = {})
        @source_questionnaire = source_questionnaire
        @target_resource = target_resource
        @options = default_options.merge(options)
      end

      # Performs the cloning operation
      #
      # @return [Decidim::Forms::Questionnaire] The cloned questionnaire
      def call
        return nil unless @source_questionnaire

        @new_questionnaire = if @options[:skip_questionnaire_creation]
                               # target_resource is already a questionnaire
                               @target_resource
                             else
                               create_questionnaire
                             end

        ActiveRecord::Base.transaction do
          clone_questions
        end

        @new_questionnaire
      end

      private

      def default_options
        {
          published: true,
          copy_metadata: true,
          skip_questionnaire_creation: false
        }
      end

      def create_questionnaire
        questionnaire_attributes = {
          questionnaire_for: @target_resource
        }

        if @options[:copy_metadata]
          questionnaire_attributes.merge!(
            title: @source_questionnaire.title,
            description: @source_questionnaire.description,
            tos: @source_questionnaire.tos
          )
        end

        questionnaire_attributes[:published_at] = if @options[:published]
                                                     @source_questionnaire.published_at || Time.current
                                                   else
                                                     nil
                                                   end

        Decidim::Forms::Questionnaire.create!(questionnaire_attributes)
      end

      def clone_questions
        @source_questionnaire.questions.each do |question|
          new_question = clone_question(question)
          clone_question_extended(question, new_question)
          clone_answer_options(question, new_question)
          clone_display_conditions(question, new_question)
          clone_matrix_rows(question, new_question)
        end
      end

      def clone_question(question)
        new_question = question.dup
        new_question.questionnaire = @new_questionnaire
        new_question.save!
        new_question
      end

      def clone_question_extended(source_question, target_question)
        if source_question.question_extended.present?
          new_question_extended = source_question.question_extended.dup
          new_question_extended.decidim_forms_question_id = target_question.id
          new_question_extended.save!
        else
          # Create default question_extended if it doesn't exist
          Decidim::Forms::Extended::QuestionExtended.create!(
            decidim_forms_question_id: target_question.id,
            min_characters: 0
          )
        end
      end

      def clone_answer_options(source_question, target_question)
        source_question.response_options.each do |option|
          new_option = option.dup
          new_option.question = target_question
          new_option.save!
        end
      end

      def clone_display_conditions(source_question, target_question)
        return unless source_question.respond_to?(:display_conditions)

        source_question.display_conditions.each do |condition|
          new_condition = condition.dup
          new_condition.question = target_question
          new_condition.save!
        end
      end

      def clone_matrix_rows(source_question, target_question)
        return unless source_question.respond_to?(:matrix_rows)

        source_question.matrix_rows.each do |row|
          new_row = row.dup
          new_row.question = target_question
          new_row.save!
        end
      end
    end
  end
end
