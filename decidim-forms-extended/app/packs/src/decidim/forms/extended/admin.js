import createDynamicFields from "src/decidim/admin/dynamic_fields.component"
import createFieldDependentInputs from "src/decidim/admin/field_dependent_inputs.component"

/*
 * Extend Decidim's `createEditableForm` with custom question types
*/
export default function createEditableFormExtended() {

  const fieldSelector = ".questionnaire-question";
  const questionTypeSelector = "select[name$=\\[question_type\\]]";
  const shortAnswerWithFormaWrappertSelector= ".questionnaire-question-short-answer-with-format"

  $(fieldSelector).each((idx, el) => {
    const $target = $(el);
    const fieldId = $target.attr("id");
    const $fieldQuestionTypeSelect = $target.find(questionTypeSelector);
    createFieldDependentInputs({
      controllerField: $fieldQuestionTypeSelect,
      wrapperSelector: fieldSelector,
      dependentFieldsSelector: shortAnswerWithFormaWrappertSelector,
      dependentInputSelector: "select",
      enablingCondition: ($field) => {
        return $field.val() === "short_answer_with_format";
      }
    });
  })
}