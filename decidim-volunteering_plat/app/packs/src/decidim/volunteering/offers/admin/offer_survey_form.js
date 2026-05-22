import createEditableQuestionnaireForm from "src/decidim/volunteering/shared/admin/questionnaire_form"
import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';

$(() => {
    const surveyForm = document.getElementById('survey-form');
    const questionModal = window.Decidim.currentDialogs['questionnaire-add-question-modal'];
    const questionTypeTriggerButton = document.getElementById('question-type-dialog-trigger-bottom');
    const questionnaireQuestionsList = document.querySelector('.questionnaire-questions-list');
    const surveyTargetGroupFieldset = document.getElementById('survey-target-group-radios');
    const surveyTargetGroups = document.getElementById('survey-target-groups');


    createFormSubmitGuard(surveyForm, { formActionsRoot: '.form-actions' });
    configureDialog(questionModal);

    $(questionModal.dialog).on('click', '.add-question', () => {
        questionModal.close();
        questionTypeTriggerButton.classList.remove('hidden');
    })

    questionnaireQuestionsList.addEventListener('questionnaire:removeQuestion', (event) => {
        const visibleChildren = event.target.querySelectorAll('.questionnaire-question:not(.hidden)').length;
        questionTypeTriggerButton.classList.toggle('hidden', !visibleChildren);
    });

    createEditableQuestionnaireForm({
        dynamicFieldOptions: {
            bindingEventSelector: questionModal.dialog
        }
    })

    if (surveyTargetGroupFieldset) {
        surveyTargetGroupFieldset.addEventListener('change', handleSurveyTargetGroupChange)
    }

    function handleSurveyTargetGroupChange(event) {
        const allOptionSelected = event.target.value === 'all'
        surveyTargetGroups.classList.toggle('hidden', allOptionSelected);
        if (allOptionSelected) {
            surveyTargetGroups.querySelectorAll('input[type="checkbox"]').forEach(checkbox => checkbox.checked = false);
        }
    }

    function configureDialog(dialog) {
        dialog.backdropTrigger = null;
        dialog.config.enableAutoFocus = true;
    }
})
