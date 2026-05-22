# frozen_string_literal: true

require "rails"
require "decidim/core"
require "decidim/forms"
require "decidim/forms/extended/short_answer_formats"

module Decidim
  module Forms
    module Extended
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Forms::Extended

        EXTRA_QUESTION_TYPES_WITH_BODY = %w(short_answer_with_format date_range time_range)
        EXTRA_QUESTION_TYPES = EXTRA_QUESTION_TYPES_WITH_BODY

        initializer "decidim_forms_extended.add_question_types" do
          config.to_prepare do
            extra_question_types = EXTRA_QUESTION_TYPES

            Decidim::Forms::Question::QUESTION_TYPES = Decidim::Forms::Question::QUESTION_TYPES + extra_question_types
            Decidim::Forms::Question::TYPES = Decidim::Forms::Question::TYPES + extra_question_types
          end
        end

        initializer "decidim_forms_extended.load_decorators" do
          config.to_prepare do
            Dir.glob("#{Engine.root}/app/decorators/**/*_decorator*.rb").each do |c|
              require_dependency(c)
            end
          end
        end

        initializer "decidim_forms_extended.overrides", after: "decidim.action_controller" do
          config.to_prepare do
            Decidim::Forms::Admin::QuestionForm.include(Decidim::Forms::Extended::Admin::QuestionForm)
            Decidim::Forms::AnswerForm.include(Decidim::Forms::Extended::AnswerForm)
            Decidim::Forms::Question.include(Decidim::Forms::Extended::Question)
          end
        end
      end
    end
  end
end
