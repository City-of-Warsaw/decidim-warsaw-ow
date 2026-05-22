import AutoButtonsByMinItemsComponent from "src/decidim/forms/admin/auto_buttons_by_min_items.component"
import AutoSelectOptionsByTotalItemsComponent from "src/decidim/forms/admin/auto_select_options_by_total_items.component"
import createLiveTextUpdateComponent from "src/decidim/forms/admin/live_text_update.component"
import AutoButtonsByPositionComponent from "src/decidim/admin/auto_buttons_by_position.component"
import AutoLabelByPositionComponent from "src/decidim/admin/auto_label_by_position.component"
import createSortList from "src/decidim/admin/sort_list.component"
import createDynamicFields from "src/decidim/volunteering/shared/registration_dynamic_fields.component"
import createFieldDependentInputs from "src/decidim/admin/field_dependent_inputs.component"
import initLanguageChangeSelect from "src/decidim/admin/choose_language"

export default function createEditableQuestionnaireForm(options = {}) {
    const wrapperSelector = ".questionnaire-questions";
    const fieldSelector = ".questionnaire-question";
    const questionTypeSelector = "select[name$=\\[question_type\\]]";
    const questionTypeHiddenInputSelector = "input[type=hidden][name$=\\[question_type\\]]";
    const answerOptionFieldSelector = ".questionnaire-question-answer-option";
    const answerOptionsWrapperSelector = ".questionnaire-question-answer-options";
    const answerOptionRemoveFieldButtonSelector = ".remove-answer-option";
    const maxChoicesWrapperSelector = ".questionnaire-question-max-choices";

    const autoButtonsByPosition = new AutoButtonsByPositionComponent({
        listSelector: ".questionnaire-question:not(.hidden)",
        hideOnFirstSelector: ".move-up-question",
        hideOnLastSelector: ".move-down-question"
    });

    const autoLabelByPosition = new AutoLabelByPositionComponent({
        listSelector: ".questionnaire-question:not(.hidden)",
        labelSelector: ".card-title span:first",
        onPositionComputed: (el, idx) => {
            $(el).find("input[name$=\\[position\\]]").val(idx);

            autoButtonsByPosition.run();
        }
    });

    const MULTIPLE_CHOICE_VALUES = ["single_option", "multiple_option"];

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

    const createSortableList = () => {
        createSortList(".questionnaire-questions-list:not(.published)", {
            handle: ".question-divider",
            placeholder: '<div style="border-style: dashed; border-color: #000"></div>',
            forcePlaceholderSize: true,
            onSortUpdate: () => {
                autoLabelByPosition.run();
                autoButtonsByPosition.run();
            }
        });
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

    const createCollapsibleQuestion = ($target) => {
        const $collapsible = $target.find(".collapsible");
        if ($collapsible.length > 0) {
            const collapsibleId = $collapsible.attr("id").replace("-question-card", "");
            const toggleAttr = `${collapsibleId}-question-card`;

            // we need to update the DOM, not just the dataset
            $target.find(".question--collapse").attr("data-controls", toggleAttr);
        }
    };

    const createDynamicFieldsForAnswerOptions = (fieldId) => {
        const autoButtons = createAutoButtonsByMinItemsForAnswerOptions(fieldId);
        const autoSelectOptions = createAutoMaxChoicesByNumberOfAnswerOptions(fieldId);

        return createDynamicFields({
            placeholderId: "questionnaire-question-answer-option-id",
            wrapperSelector: `#${fieldId} ${answerOptionsWrapperSelector}`,
            containerSelector: ".questionnaire-question-answer-options-list",
            fieldSelector: answerOptionFieldSelector,
            addFieldButtonSelector: ".add-answer-option",
            fieldTemplateSelector: ".decidim-answer-option-template",
            removeFieldButtonSelector: answerOptionRemoveFieldButtonSelector,
            onAddField: () => {
                autoButtons.run();
                autoSelectOptions.run();
            },
            onRemoveField: () => {
                autoButtons.run();
                autoSelectOptions.run();
            }
        });
    };

    const dynamicFieldsForAnswerOptions = {};

    const isMultipleChoiceOption = (value) => {
        return MULTIPLE_CHOICE_VALUES.indexOf(value) >= 0;
    }

    const setupInitialQuestionAttributes = ($target, questionType) => {
        const fieldId = $target.attr("id");
        const $fieldQuestionTypeSelect = $target.find(questionTypeSelector);
        const $fieldQuestionTypeHiddenInput = $target.find(questionTypeHiddenInputSelector);

        if (questionType) {
            $fieldQuestionTypeSelect.val(questionType);
            $fieldQuestionTypeHiddenInput.val(questionType);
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
                return $field.val() === "multiple_option";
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

        $fieldQuestionTypeSelect.on("change", onQuestionTypeChange);

        onQuestionTypeChange();
    }

    const hideDeletedQuestion = ($target) => {
        const inputDeleted = $target.find("input[name$=\\[deleted\\]]").val();

        if (inputDeleted === "true") {
            $target.addClass("hidden");
            $target.hide();
        }
    }

    const updateQuestionType = ($target, questionTypeButton) => {
        const questionType = $(questionTypeButton).find('.add-question-label').html();
        const $questionTypeIcon = $(questionTypeButton).find('.questionnaire-question-type-icon svg');
        const $questionTypeElement = $target.find('.questionnaire-question-type');
        const $questionTypeIconElement = $target.find('.questionnaire-question-type-icon');
        $questionTypeElement.html(questionType);
        $questionTypeIconElement.append($questionTypeIcon.clone())
        $questionTypeIconElement.attr('data-field-type', $(questionTypeButton).data('field-type'));
    }

    createDynamicFields({
        placeholderId: "questionnaire-question-id",
        wrapperSelector: wrapperSelector,
        containerSelector: ".questionnaire-questions-list",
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
        ...options.dynamicFieldOptions,
        onAddField: ($field, context) => {
            const {triggerElement} = context;
            setupInitialQuestionAttributes($field, triggerElement.dataset.fieldType);
            updateQuestionType($field, triggerElement)
            createSortableList();

            autoLabelByPosition.run();
            autoButtonsByPosition.run();

            initLanguageChangeSelect($field.find("select.language-change").toArray());

            // instead of initialize specific stuff, we send an event, with the DOM fragment we wanna update/refresh/bind
            document.dispatchEvent(new CustomEvent("ajax:loaded", {detail: $field[0]}));
            document.querySelector(".questionnaire-questions-list")
            .dispatchEvent(new CustomEvent("questionnaire:addQuestion", {detail: $field[0]}));
        },
        onRemoveField: ($field) => {
            autoLabelByPosition.run();
            autoButtonsByPosition.run();

            $field.find(answerOptionRemoveFieldButtonSelector).each((idx, el) => {
                dynamicFieldsForAnswerOptions[$field.attr("id")]._removeField(el);
            });
            document.querySelector(".questionnaire-questions-list")
            .dispatchEvent(new CustomEvent("questionnaire:removeQuestion", {detail: $field[0]}));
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

    createSortableList();

    $(fieldSelector).each((idx, el) => {
        const $target = $(el);

        hideDeletedQuestion($target);
        setupInitialQuestionAttributes($target);
    });

    autoLabelByPosition.run();
    autoButtonsByPosition.run();
}
