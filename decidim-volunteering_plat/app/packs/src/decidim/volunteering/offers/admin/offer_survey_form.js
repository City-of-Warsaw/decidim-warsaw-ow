import createEditableQuestionnaireForm from "src/decidim/volunteering/shared/admin/questionnaire_form"
import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';
import TargetGroupRecipientsPreview from 'src/decidim/volunteering/offers/admin/target_group_recipients_preview';

$(() => {
    const surveyForm = document.getElementById('survey-form');
    const questionModal = window.Decidim.currentDialogs['questionnaire-add-question-modal'];
    const questionTypeTriggerButton = document.getElementById('question-type-dialog-trigger-bottom');
    const questionnaireQuestionsList = document.querySelector('.questionnaire-questions-list');
    const surveyTargetGroupFieldset = document.getElementById('survey-target-group-radios');
    const surveyTargetGroups = document.getElementById('survey-target-groups');
    const recipientsPreviewContainer = document.getElementById('survey-recipients-summary') ||
        document.querySelector('[data-target-group-recipients-preview]');
    let recipientsPreview = null;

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

    if (surveyTargetGroups) {
        surveyTargetGroups.addEventListener('change', handleSurveyTargetGroupFiltersChange)
    }

    initializeRecipientsPreview();
    syncRecipientsSummaryVisibility();

    function handleSurveyTargetGroupChange(event) {
        if (event.target.type !== 'radio') {
            return;
        }

        const allOptionSelected = event.target.value === 'all'
        surveyTargetGroups?.classList.toggle('hidden', allOptionSelected);
        if (allOptionSelected) {
            surveyTargetGroups?.querySelectorAll('input[type="checkbox"]').forEach(checkbox => checkbox.checked = false);
        }

        syncRecipientsSummaryVisibility();
    }

    function handleSurveyTargetGroupFiltersChange(event) {
        if (event.target.type !== 'checkbox') {
            return;
        }

        syncRecipientsSummaryVisibility();
    }

    function initializeRecipientsPreview() {
        if (!recipientsPreviewContainer) {
            return;
        }

        recipientsPreview = new TargetGroupRecipientsPreview(recipientsPreviewContainer, {
            shouldSkipUpdate: () => !isRecipientsSummaryVisible(),
            buildQueryParams: () => ({
                target_group: getSelectedTargetGroupValue(),
                position_ids: collectCheckedValues('positions'),
                task_team_ids: collectCheckedValues('task_teams'),
                offer_tag_ids: collectCheckedValues('offer_tag_ids')
            })
        });

        const originalRenderPreview = recipientsPreview.renderPreview.bind(recipientsPreview);
        recipientsPreview.renderPreview = (preview) => {
            applySummaryState(preview.state);
            originalRenderPreview(preview);
        };
    }

    function syncRecipientsSummaryVisibility() {
        if (!recipientsPreviewContainer) {
            return;
        }

        const visible = isRecipientsSummaryVisible();
        recipientsPreviewContainer.classList.toggle('hidden', !visible);

        if (visible) {
            recipientsPreview?.update();
        }
    }

    function isRecipientsSummaryVisible() {
        const targetGroup = getSelectedTargetGroupValue();

        return targetGroup === 'all' || targetGroup === 'narrow';
    }

    function applySummaryState(state) {
        if (!recipientsPreviewContainer) {
            return;
        }

        const ready = state === 'ready';
        recipientsPreviewContainer.dataset.state = state || '';
        recipientsPreviewContainer.classList.toggle('border-success-200', ready);
        recipientsPreviewContainer.classList.toggle('bg-success-50', ready);
        recipientsPreviewContainer.classList.toggle('text-success-800', ready);
        recipientsPreviewContainer.classList.toggle('border-error-200', !ready);
        recipientsPreviewContainer.classList.toggle('bg-error-50', !ready);
        recipientsPreviewContainer.classList.toggle('text-error-800', !ready);
    }

    function getSelectedTargetGroupValue() {
        if (!surveyTargetGroupFieldset) {
            return 'all';
        }

        const selectedRadio = surveyTargetGroupFieldset.querySelector('input[type="radio"]:checked');
        return selectedRadio?.value || null;
    }

    function collectCheckedValues(fieldName) {
        if (!surveyTargetGroups) {
            return [];
        }

        return [...surveyTargetGroups.querySelectorAll(`input[type="checkbox"][name*="${fieldName}"]:checked`)]
            .map((checkbox) => checkbox.value);
    }

    function configureDialog(dialog) {
        dialog.backdropTrigger = null;
        dialog.config.enableAutoFocus = true;
    }
})
