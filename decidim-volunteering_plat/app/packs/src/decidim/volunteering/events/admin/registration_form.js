/* eslint-disable max-lines */
/* eslint-disable require-jsdoc */

import AutoButtonsByMinItemsComponent from "src/decidim/forms/admin/auto_buttons_by_min_items.component"
import AutoSelectOptionsByTotalItemsComponent
    from "src/decidim/forms/admin/auto_select_options_by_total_items.component"
import createLiveTextUpdateComponent from "src/decidim/forms/admin/live_text_update.component"
import AutoButtonsByPositionComponent from "src/decidim/admin/auto_buttons_by_position.component"
import AutoLabelByPositionComponent from "src/decidim/volunteering/shared/admin/auto_label_by_position.component"
import createSortList from "src/decidim/admin/sort_list.component"
import createDynamicFields from "src/decidim/volunteering/shared/registration_dynamic_fields.component"
import createFieldDependentInputs from "src/decidim/admin/field_dependent_inputs.component"
import {syncFormValidatorInputs} from "src/decidim/utils/form_util"
import {registerOfferFormValidators} from "src/decidim/volunteering/offers/admin/offer_form_validators"

$(() => {
    const questionnaireFormCreatorModal = window.Decidim.currentDialogs['questionnaire-form-creator-modal']
    const questionnaireAddQuestionModal = window.Decidim.currentDialogs['questionnaire-add-question-modal']
    const $eventForm = $('#event-form');
    const $formCreatorBar = $eventForm.find('.form-creator-bar');
    const $registrationCreatorContent = $('#registration-creator');
    const fieldSelector = ".questionnaire-question";
    const wrapperSelector = ".questionnaire-questions";
    const questionsListSelector = ".questionnaire-questions-list";
    const answerOptionFieldSelector = ".questionnaire-question-answer-option";
    const answerOptionRemoveFieldButtonSelector = ".remove-answer-option";
    const answerOptionsWrapperSelector = ".questionnaire-question-answer-options";
    const maxChoicesWrapperSelector = ".questionnaire-question-max-choices";
    const questionTypeSelector = "select[name$=\\[question_type\\]]";
    const $questionTypeDialogTrigger = $('#question-type-dialog-trigger');
    const $addQuestionBtn = $('.add-question');
    const $questionnaireCloseButton = $(questionnaireFormCreatorModal.dialog).find('[data-dialog-close]');
    const $questionnaireDialogCloseButton = $(questionnaireFormCreatorModal.dialog).find(
            '#questionnaire-dialog-close-button');
    const $questionsLimitMessage = $('#questions-limit-message');
    const QUESTIONS_LIMIT = $(wrapperSelector).data().questionsLimit

    configureDialog(questionnaireFormCreatorModal);
    configureDialog(questionnaireAddQuestionModal);
    if ($questionnaireCloseButton) {
        $questionnaireCloseButton.remove();
    }

    questionnaireFormCreatorModal.dialog.addEventListener('open.dialog', e => {
        $registrationCreatorContent.show();
        $formCreatorBar.removeClass('invalid');
        $(questionnaireFormCreatorModal.dialog).find('[data-dialog-container]').append($registrationCreatorContent)
    })

    questionnaireFormCreatorModal.dialog.addEventListener('close.dialog', e => {
        $registrationCreatorContent.hide();
        $eventForm.append($registrationCreatorContent)
    })

    const dynamicFieldsForAnswerOptions = {};

    let $currentQuestionTypeButton = null;

    $addQuestionBtn.on('click', event => {
        disableDialogAutoFocus(questionnaireAddQuestionModal)
        $currentQuestionTypeButton = $(event.currentTarget);

        if (!canAddQuestion()) {
            event.preventDefault();
            event.stopPropagation();
            $questionTypeDialogTrigger.attr('disabled', 'true');
            $addQuestionBtn.attr('disabled', 'true');
            $questionsLimitMessage.show();
        }
    });

    const disableDialogAutoFocus = (dialog) => dialog.config.enableAutoFocus = false;
    const enableDialogAutoFocus = (dialog) => dialog.config.enableAutoFocus = true;

    const createAutoMaxChoicesByNumberOfAnswerOptions = (fieldId) => {
        return new AutoSelectOptionsByTotalItemsComponent({
            wrapperSelector: fieldSelector,
            selectSelector: `${maxChoicesWrapperSelector} select`,
            listSelector: `#${fieldId} ${answerOptionsWrapperSelector} .questionnaire-question-answer-option:not(.hidden)`
        })
    };

    const createAutoButtonsByMinItemsForAnswerOptions = (fieldId) => {
        return new AutoButtonsByMinItemsComponent({
            wrapperSelector: fieldSelector,
            listSelector: `#${fieldId} ${answerOptionsWrapperSelector} .questionnaire-question-answer-option:not(.hidden)`,
            minItems: 2,
            hideOnMinItemsOrLessSelector: answerOptionRemoveFieldButtonSelector
        })
    };

    const createCollapsibleQuestion = ($target) => {
        const $collapsible = $target.find(".collapsible");
        if ($collapsible.length > 0) {
            const collapsibleId = $collapsible.attr("id").replace("-question-card", "");
            const toggleAttr = `${collapsibleId}-question-card`;

            // we need to update the DOM, not just the dataset
            $target.find(".question--collapse").attr("data-controls", toggleAttr);
        }
    };

    const createDynamicQuestionTitle = (fieldId) => {
        const targetSelector = `#${fieldId} .question-title-statement`;
        const locale = $(targetSelector).data("locale");
        const maxLength = $(targetSelector).data("max-length");
        const omission = $(targetSelector).data("omission");
        const placeholder = $(targetSelector).data("placeholder");

        return createLiveTextUpdateComponent({
            inputSelector: `#${fieldId} input[name$=\\[body_${locale}\\]]`,
            targetSelector: targetSelector,
            maxLength: maxLength,
            omission: omission,
            placeholder: placeholder
        });
    }

    const setupInitialQuestionAttributes = ($target) => {
        const fieldId = $target.attr("id");
        const $fieldQuestionTypeSelect = $target.find(questionTypeSelector);
        const $fieldTypeElement = $target.find('.questionnaire-question-type');
        const $fieldTypeIconElement = $target.find('.questionnaire-question-type-icon');

        if ($currentQuestionTypeButton) {
            $fieldTypeElement.html($currentQuestionTypeButton.find('.add-question-label').html());
            $fieldTypeIconElement.html($currentQuestionTypeButton.find('.add-question-icon').html());
            $fieldTypeIconElement.attr('data-field-type', $currentQuestionTypeButton.data('field-type'));
        }

        createCollapsibleQuestion($target);
        createDynamicQuestionTitle(fieldId);

        createFieldDependentInputs({
            controllerField: $fieldQuestionTypeSelect,
            wrapperSelector: fieldSelector,
            dependentFieldsSelector: answerOptionsWrapperSelector,
            dependentInputSelector: `${answerOptionFieldSelector} input`,
            enablingCondition: ($field) => {
                return isMultipleChoiceOption($field.val());
            }
        });

        createFieldDependentInputs({
            controllerField: $fieldQuestionTypeSelect,
            wrapperSelector: fieldSelector,
            dependentFieldsSelector: maxChoicesWrapperSelector,
            dependentInputSelector: "select",
            enablingCondition: ($field) => {
                return $field.val() === "multiple_option" || $field.val() === "matrix_multiple";
            }
        });

        dynamicFieldsForAnswerOptions[fieldId] = createDynamicFieldsForAnswerOptions(fieldId);

        const dynamicFieldsAnswerOptions = dynamicFieldsForAnswerOptions[fieldId];

        const onQuestionTypeChange = () => {
            if (isMultipleChoiceOption($fieldQuestionTypeSelect.val())) {
                const nOptions = $fieldQuestionTypeSelect.parents(fieldSelector).find(answerOptionFieldSelector).length;

                if (nOptions === 0) {
                    dynamicFieldsAnswerOptions._addField();
                    dynamicFieldsAnswerOptions._addField();
                }
            }
        };

        onQuestionTypeChange();
    }

    const MULTIPLE_CHOICE_VALUES = ["single_option", "multiple_option"];

    const isMultipleChoiceOption = (value) => {
        return MULTIPLE_CHOICE_VALUES.indexOf(value) >= 0;
    }

    const createDynamicFieldsForAnswerOptions = (fieldId) => {
        const autoButtons = createAutoButtonsByMinItemsForAnswerOptions(fieldId);
        const autoSelectOptions = createAutoMaxChoicesByNumberOfAnswerOptions(fieldId);

        return createDynamicFields({
            placeholderId: "questionnaire-question-response-option-id",
            wrapperSelector: `#${fieldId} ${answerOptionsWrapperSelector}`,
            containerSelector: ".questionnaire-question-answer-options-list",
            fieldSelector: answerOptionFieldSelector,
            addFieldButtonSelector: ".add-answer-option",
            fieldTemplateSelector: ".decidim-answer-option-template",
            removeFieldButtonSelector: answerOptionRemoveFieldButtonSelector,
            onAddField: () => {
                autoButtons.run();
                autoSelectOptions.run();
                updateFormValidation();
            },
            onRemoveField: ($field) => {
                autoButtons.run();
                autoSelectOptions.run();
                updateFormValidation();
                removeQuestionValidations($field);
            }
        });
    };

    const autoButtonsByPosition = new AutoButtonsByPositionComponent({
        listSelector: ".questionnaire-question:not(.hidden)",
        hideOnFirstSelector: ".move-up-question",
        hideOnLastSelector: ".move-down-question"
    });

    const autoLabelByPosition = new AutoLabelByPositionComponent({
        listSelector: ".questionnaire-question:not(.hidden)",
        labelSelector: ".card-title span:first",
        onPositionComputed: (el, idx) => {
            $(el).find("input[name$=\\[position\\]]:not([name*=\\[matrix_rows\\]])").val(idx);

            autoButtonsByPosition.run();
        }
    });

    const createSortableList = () => {
        createSortList(`${questionsListSelector}:not(.published)`, {
            handle: ".question-divider",
            placeholder: '<div style="border-style: dashed; border-color: #000"></div>',
            forcePlaceholderSize: true,
            onSortUpdate: () => {
                autoLabelByPosition.run();
                autoButtonsByPosition.run();
            }
        });
    };

    function configureDialog(dialog) {
        dialog.backdropTrigger = null;
        dialog.config.enableAutoFocus = true;
    }

    createDynamicFields({
        bindingEventSelector: questionnaireAddQuestionModal.dialog,
        placeholderId: "questionnaire-question-id",
        wrapperSelector: wrapperSelector,
        containerSelector: questionsListSelector,
        fieldSelector: fieldSelector,
        addFieldButtonSelector: ".add-question",
        addSeparatorButtonSelector: ".add-separator",
        addTitleAndDescriptionButtonSelector: ".add-title-and-description",
        fieldTemplateSelector: ".decidim-question-template",
        separatorTemplateSelector: ".decidim-separator-template",
        TitleAndDescriptionTemplateSelector: ".decidim-title-and-description-template",
        removeFieldButtonSelector: ".remove-question",
        moveUpFieldButtonSelector: ".move-up-question",
        moveDownFieldButtonSelector: ".move-down-question",
        onAddField: ($field) => {
            closeQuestionnaireQuestionTypeModal();
            const $questionTypeSelect = $field.find(questionTypeSelector)
            const fieldType = $currentQuestionTypeButton.data('fieldType');
            $questionTypeSelect.val(fieldType);
            $questionTypeSelect.parent().next().val(fieldType);
            setupInitialQuestionAttributes($field);
            $questionTypeSelect.remove();
            $currentQuestionTypeButton = null;
            createSortableList();

            autoLabelByPosition.run();
            autoButtonsByPosition.run();

            if (!canAddQuestion()) {
                $questionTypeDialogTrigger.attr('disabled', 'true');
                $addQuestionBtn.attr('disabled', 'true');
                $questionsLimitMessage.show();
            }
            setupQuestion($field);

            // instead of initialize specific stuff, we send an event, with the DOM fragment we wanna update/refresh/bind
            document.dispatchEvent(new CustomEvent("ajax:loaded", {detail: $field[0]}));
            expandQuestion($field);
            focusQuestionFirstElement($field);
            updateFormValidation();
        },
        onRemoveField: ($field) => {
            autoLabelByPosition.run();
            autoButtonsByPosition.run();

            $field.find(answerOptionRemoveFieldButtonSelector).each((idx, el) => {
                dynamicFieldsForAnswerOptions[$field.attr("id")]._removeField(el);
            });

            if (canAddQuestion()) {
                $questionTypeDialogTrigger.removeAttr('disabled');
                $addQuestionBtn.removeAttr('disabled');
                $questionsLimitMessage.hide();
            }
            updateFormValidation();
        },
        onMoveUpField: () => {
            autoLabelByPosition.run();
            autoButtonsByPosition.run();
        },
        onMoveDownField: () => {
            autoLabelByPosition.run();
            autoButtonsByPosition.run();
        }
    });

    const expandQuestion = ($field) => $field.find('.question--collapse').click();

    const focusQuestionFirstElement = ($field) => {
        requestAnimationFrame(() => $field.find('input').first().focus())
    };

    const setupQuestion = ($field) => {
        const $form = getQuestionnaireFormContainer()
        $field[0]
            .querySelectorAll(`[name*="[body_${Decidim.config.config.default_locale}]"]`)
            .forEach(input => {
                input.setAttribute('required', 'true');
                const form = $form[0];
                syncFormValidatorInputs(form);
                const formValidator = Stimulus.getControllerForElementAndIdentifier(form, 'form-validator')?.formValidator;
                formValidator?.addAccessibilityAttributes(input);
                const errorElement = createErrorElement(Decidim.config.config.messages.decidim.forms.errors.error);
                input.parentElement.appendChild(errorElement);
            })
    }

    const createErrorElement = (message) => {
        const element = document.createElement('span');
        element.classList.add('form-error');
        element.role = 'alert';
        element.innerText = message;
        return element
    }

    const closeQuestionnaireQuestionTypeModal = () => questionnaireAddQuestionModal.close();

    const hideDeletedQuestion = ($target) => {
        const inputDeleted = $target.find("input[name$=\\[deleted\\]]").val();

        if (inputDeleted === "true") {
            $target.addClass("hidden");
            $target.hide();
        }
    }

    const canAddQuestion = () => {
        const $storableQuestions = getStorableQuestions();

        return $storableQuestions.length < QUESTIONS_LIMIT;
    }

    const getStorableQuestions = () => {
        const $questionPanels = $(questionsListSelector).find('.panel-question-card');
        return $questionPanels.find('> input[name$=\"[deleted]\"]').filter((_, element) => element.value === 'false');
    }

    const getQuestionnaireFormContainer = () => $(questionnaireFormCreatorModal.dialog).find('[data-dialog-container]');

    const handleCloseQuestionnaireAddQuestionModal = () => {
        enableDialogAutoFocus(questionnaireAddQuestionModal);
    }

    const handleQuestionnaireFormCreatorModalKeydownEvent = (event) => {
        if (event.key === 'Escape') {
            event.preventDefault();
            event.stopImmediatePropagation();
        }
    }

    const handleSaveAndCloseQuestionnaireForm = (event) => {
        event.preventDefault();
        const $formContainer = getQuestionnaireFormContainer();
        const validatorResult = validateForm($formContainer);
        const validForm = validatorResult && $formContainer[0].checkValidity();
        if (validForm) {
            questionnaireFormCreatorModal.close();
            return;
        }
        const firstInvalidField = $formContainer[0].querySelector('[aria-invalid="true"]');
        if (!firstInvalidField) {
            return;
        }
        const collapseButton = firstInvalidField.closest('.questionnaire-question').querySelector('.question--collapse');
        if (collapseButton.ariaExpanded === 'false') {
            collapseButton.click();
        }
        firstInvalidField.focus();
    }

    const updateFormValidation = () => {
        syncFormValidatorInputs(getQuestionnaireFormContainer()[0]);
    }

    const removeQuestionValidations = ($question) => {
        console.log($question);
    }

    const validateForm = ($form) => {
        const form = $form[0];
        syncFormValidatorInputs(form);
        const formValidator = Stimulus.getControllerForElementAndIdentifier(form, 'form-validator')?.formValidator;
        if (!formValidator) {
            return form.checkValidity();
        }
        registerOfferFormValidators(formValidator);
        return formValidator.validateEntireForm();
    }

    questionnaireFormCreatorModal.dialog.addEventListener('keydown', handleQuestionnaireFormCreatorModalKeydownEvent)
    questionnaireAddQuestionModal.dialog.addEventListener('close.dialog', handleCloseQuestionnaireAddQuestionModal);
    $questionnaireDialogCloseButton.on('click', handleSaveAndCloseQuestionnaireForm);

    $(fieldSelector).each((idx, el) => {
        const $target = $(el);

        hideDeletedQuestion($target);
        setupInitialQuestionAttributes($target);
    });
    createSortableList();
})
