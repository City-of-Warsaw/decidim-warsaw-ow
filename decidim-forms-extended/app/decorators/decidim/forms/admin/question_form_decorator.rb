# frozen_string_literal: true

module Decidim::Forms::Admin::QuestionFormDecorator
  def self.decorate
    Decidim::Forms::Admin::QuestionForm.class_eval do
      attribute :short_answer_format, String
    end
  end
end

::Decidim::Forms::Admin::QuestionFormDecorator.decorate

# Remove callbacks that impede validating the form.
# Question type constants are frozen in Decidim 0.30, so the engine reassigns
# them. The inclusion callback is removed only when it is still present.
[Decidim::Forms::Admin::QuestionForm, Decidim::Forms::Question].each do |klass|
  callback = klass.__callbacks[:validate].send(:chain).find do |candidate|
    candidate.kind == :before &&
      candidate.filter.is_a?(ActiveModel::Validations::InclusionValidator) &&
      candidate.filter.attributes.include?(:question_type)
  end
  klass.__callbacks[:validate].send(:chain).delete(callback) if callback
end
# validator= Decidim::Forms::Admin::QuestionForm.validators.find {|v| v.kind_of?(ActiveModel::Validations::InclusionValidator) && v.attributes.include?(:question_type)}
# Decidim::Forms::Admin::QuestionForm.validators.remove(validator)
