# frozen_string_literal: true

module Decidim::Forms::Admin::QuestionFormDecorator
  def self.decorate
    Decidim::Forms::Admin::QuestionForm.class_eval do
      attribute :short_answer_format, String
    end
  end
end

::Decidim::Forms::Admin::QuestionFormDecorator.decorate

# Remove callbacks that impede validating the form
callback= Decidim::Forms::Admin::QuestionForm.__callbacks[:validate].send(:chain).find {|c| c.kind == :before && c.filter.kind_of?(ActiveModel::Validations::InclusionValidator) && c.filter.attributes.include?(:question_type)}
Decidim::Forms::Admin::QuestionForm.__callbacks[:validate].send(:chain).delete(callback)
callback= Decidim::Forms::Question.__callbacks[:validate].send(:chain).find {|c| c.kind == :before && c.filter.kind_of?(ActiveModel::Validations::InclusionValidator) && c.filter.attributes.include?(:question_type)}
Decidim::Forms::Question.__callbacks[:validate].send(:chain).delete(callback)
# validator= Decidim::Forms::Admin::QuestionForm.validators.find {|v| v.kind_of?(ActiveModel::Validations::InclusionValidator) && v.attributes.include?(:question_type)}
# Decidim::Forms::Admin::QuestionForm.validators.remove(validator)
