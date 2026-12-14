import {createRegistrationFormPreview} from "./registration_form_preview";
import {createFormPaginator} from 'src/decidim/volunteering/shared/form_paginator';
import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';
import {isCurrentStepValid} from './offer_form_steps_validator'
import {
    hasPresentPositions,
    hasPresentTasks,
    isCheckboxGroupSatisfied,
    togglePositionsRequiredErrorMessage,
    toggleTasksRequiredErrorMessage,
} from "src/decidim/volunteering/offers/admin/offer_form_helpers";
import {saveDraftHandler} from "./offer_form/save_draft_handler";
import {
    createGroupVolunteeringTypeFormHandler,
} from "./offer_form/group_volunteering_type_form_handler";
import {createRegistrationMethodFormHandler} from "./offer_form/registration_method_form_handler";
import {createAgeFormHandler} from "./offer_form/age_form_handler";
import {createRecipientsTypeFormHandler} from "./offer_form/recipients_type_form_handler";
import {createPositionsFormHandler} from "./offer_form/positions_form_handler";
import {createVolunteersManagementModulesFormHandler} from "./offer_form/volunteers_management_modules_form_handler";
import {createGroupSizeFormHandler} from "./offer_form/group_size_form_handler";
import {createEngagementTimeFormHandler} from "./offer_form/engagement_time_form_handler";
import {createLocationFormHandler} from "./offer_form/location_form_handler";
import {createFormChangeHandler} from "./offer_form/form_change_handler";
import {registerOfferFormValidators} from "./offer_form_validators";

$(() => {
    const offerForm = document.getElementById('offer-form');
    registerOfferFormValidators(Stimulus.getControllerForElementAndIdentifier(offerForm, 'form-validator').formValidator);
    const isNewForm = offerForm.classList.contains('new_offer');
    const isEditOfferForm = offerForm.classList.contains('edit_offer');
    const formSubmitButton = offerForm.querySelector('[type="submit"]');

    const registrationFormPreviewTrigger = document.getElementById('registration-form-preview-btn');

    const questionnaireQuestionsContainer = document.querySelector('.questionnaire-questions');
    const registrationFormPreviewBuilder = createRegistrationFormPreview(questionnaireQuestionsContainer);
    const registrationGroupQuestionnaireFieldsList = document.getElementById('registration-group-questionnaire-fixed-fields');
    const registrationIndividualQuestionnaireFieldsList = document.getElementById('registration-individual-questionnaire-fixed-fields');
    const individualFixedFieldsPreview = document.getElementById('individual-fixed-fields');
    const groupFixedFieldsPreview = document.getElementById('group-fixed-fields');
    const managementSection = document.getElementById('management-section');

    //section buttons
    const sectionButtons = document.querySelectorAll('.steps__step'); // Change to your actual selector
    const createOfferButton = document.getElementById('create_button');
    //form cards
    const formCards = document.querySelectorAll('.form_card'); // Change to your actual selector
    createEngagementTimeFormHandler()
    createLocationFormHandler();
    const groupSizeFormHandler = createGroupSizeFormHandler();
    const positionsFormHandler = createPositionsFormHandler({ newForm: isNewForm});
    const volunteersManagementFormHandler = createVolunteersManagementModulesFormHandler({ newForm: isNewForm});
    const recipientsTypeFormHandler = createRecipientsTypeFormHandler({
        onIndividualsSelected: () => showSingleSections(),
        onGroupsSelected: () => showGroupSections(),
        onChange: () => updateRegistrationFormFixedListItems()
    });
    const groupVolunteeringTypeFormHandler = createGroupVolunteeringTypeFormHandler({
      onChange: () => updateRegistrationFormFixedListItems()
    });
    const ageFormHandler = createAgeFormHandler(groupVolunteeringTypeFormHandler, recipientsTypeFormHandler);
    const registrationMethodFormHandler = createRegistrationMethodFormHandler({
        onChange: () => removeQuestionnaireQuestions(),
        onInternalRegistrationSelect: () => {
            managementSection.classList.remove('hidden');
            positionsFormHandler.hasSelectedOption() && positionsFormHandler.setPositionsVisible(recipientsTypeFormHandler.isIndividualRecipientTypeSelected());
            volunteersManagementFormHandler.hasSelectedOption() && volunteersManagementFormHandler.setManagementVisible(recipientsTypeFormHandler.isIndividualRecipientTypeSelected());
        },
        onExternalRegistrationSelect: () => {
            managementSection.classList.add('hidden');
            positionsFormHandler.hasSelectedOption() && positionsFormHandler.setPositionsVisible(false);
            volunteersManagementFormHandler.hasSelectedOption() && volunteersManagementFormHandler.setManagementVisible(false);
        }
    });

    groupVolunteeringTypeFormHandler.initialize(ageFormHandler);
    recipientsTypeFormHandler.initialize(ageFormHandler, groupSizeFormHandler, groupVolunteeringTypeFormHandler, positionsFormHandler, volunteersManagementFormHandler);
    registrationMethodFormHandler.initialize(positionsFormHandler, volunteersManagementFormHandler);
    positionsFormHandler.initialize(recipientsTypeFormHandler, registrationMethodFormHandler);
    volunteersManagementFormHandler.initialize(recipientsTypeFormHandler, registrationMethodFormHandler);
    createFormSubmitGuard(offerForm, { formActionsRoot: '.form-actions', formActionButtonsSelector: 'button[type="submit"],button[data-action-url]' });

    const getCurrentStepRootElement = () => [...formCards].find(element => !element.classList.contains('hidden'))

    const formPaginator = createFormPaginator(offerForm, {
        nextButtonSelector: '#next-step-button',
        previousButtonSelector: '#previous-step-button',
        maxPageNumber: 4,
        canGoNext: () => {
            const currentPage = formPaginator.getCurrentPage();
            const additionalValidations = [];
            if (currentPage === 3) {
                additionalValidations.push(hasPresentTasks(), hasPresentPositions())
                toggleTasksRequiredErrorMessage();
                togglePositionsRequiredErrorMessage();
            }

            return isCurrentStepValid(getCurrentStepRootElement()) && additionalValidations.every(valid => valid)
        },
        pageChange: (page) => {
            if (createOfferButton) {
                createOfferButton.classList.toggle("!hidden", !formPaginator.isLastPage());
            }
            formCards.forEach((card, index) => {
                card.classList.toggle('hidden', index !== page - 1);
            });
            sectionButtons.forEach((element, index) => {
                element.classList.toggle('active', index <= page - 1);
                element.classList.toggle('current', index === page - 1);
            });
            scrollTo(0, 0);
        }
    });

    if (registrationFormPreviewTrigger) {
        registrationFormPreviewTrigger.addEventListener('click', () => {
            registrationFormPreviewBuilder.update()
        });
    }

    sectionButtons[0].classList.add('active')

    focusFirstInvalidControl();
    positionsFormHandler.setPositionsRequired(recipientsTypeFormHandler.isIndividualRecipientTypeSelected());
    updateRegistrationFormFixedListItems();

    offerForm.addEventListener("invalid.formvalidator", (event) => {
        toggleControlErrorMessage(event.detail?.input || event.target, false);
    }, true);

    offerForm.addEventListener("valid.formvalidator", (event) => {
        toggleControlErrorMessage(event.detail?.input || event.target, true);
    }, true);

    function removeQuestionnaireQuestions() {
        questionnaireQuestionsContainer.querySelectorAll('.remove-question')
          .forEach(button => button.click());
    }

    function showGroupSections() {
        groupVolunteeringTypeFormHandler.setSectionVisible(true);
        positionsFormHandler.setPositionsVisible(false);
        volunteersManagementFormHandler.setManagementVisible(false);
        groupSizeFormHandler.setGroupSizeVisible(true);
        registrationGroupQuestionnaireFieldsList.classList.remove('hidden');
        registrationIndividualQuestionnaireFieldsList.classList.add('hidden');
        individualFixedFieldsPreview.classList.add('hidden');
        groupFixedFieldsPreview.classList.remove('hidden');
    }

    function showSingleSections() {
        groupVolunteeringTypeFormHandler.setSectionVisible(false);
        positionsFormHandler.setPositionsVisible(registrationMethodFormHandler.isDecidimSelected());
        volunteersManagementFormHandler.setManagementVisible(registrationMethodFormHandler.isDecidimSelected());
        groupSizeFormHandler.setGroupSizeVisible(false);
        registrationGroupQuestionnaireFieldsList.classList.add('hidden');
        registrationIndividualQuestionnaireFieldsList.classList.remove('hidden');
        individualFixedFieldsPreview.classList.remove('hidden');
        groupFixedFieldsPreview.classList.add('hidden');
    }

    const $form = $(".offers_form");

    if ($form.length > 0) {
        showAlertWhenFormIsDirty($form);

        const $positions = $form.find(".offer-positions");

        // Function to show/hide positions and remove/restore inputs
        const showPositions = ($positionsContainer) => {
            // Find radio buttons directly by name attribute
            const $radioButtons = $form.find("input[name='offer[positions_enabled]']");
            const selectedValue = $radioButtons.filter(':checked').val();
            const isPositionsEnabled = selectedValue === 'true';

            if (isPositionsEnabled) {
                $positionsContainer.show();
                // Restore position inputs if they were removed
                restorePositionInputs($positionsContainer);
            } else {
                $positionsContainer.hide();
                // Remove all position inputs from DOM so they won't be submitted
                removePositionInputs($positionsContainer);
            }
        };

        // Store original position data so we can restore it
        let originalPositionsData = null;

        const removePositionInputs = ($container) => {
            const $positionsList = $container.find('.offer-positions-list');

            // Store original data before removing
            if (!originalPositionsData) {
                originalPositionsData = $positionsList.html();
            }

            // Remove all position field containers
            $positionsList.empty();
        };

        const restorePositionInputs = ($container) => {
            const $positionsList = $container.find('.offer-positions-list');

            // Only restore if we have original data and container is empty
            if (originalPositionsData && $positionsList.children().length === 0) {
                $positionsList.html(originalPositionsData);

                // Re-initialize any dynamic field handlers for restored positions
                if (typeof window.initializePositionFields === 'function') {
                    window.initializePositionFields();
                }
            }
        };

        // Initialize positions visibility on page load with slight delay to ensure DOM is ready
        setTimeout(() => {
            const $radioButtons = $form.find("input[name='offer[positions_enabled]']");

            // Check if any radio button is selected
            const hasSelection = $radioButtons.filter(':checked').length > 0;

            if (hasSelection) {
                showPositions($positions);
            } else {
                // If no selection, try to initialize based on form data or assume disabled

                // Check if there are any position inputs already present
                const hasPositionInputs = $positions.find('input[type="text"], textarea').length > 0;

                if (!hasPositionInputs) {
                    $positions.hide();
                    removePositionInputs($positions);
                } else {
                    $positions.show();
                }
            }
        }, 100);

        // events - listen for both change and input events to catch all updates
        $form.on("change input", "input[name='offer[positions_enabled]']", (ev) => {
            showPositions($positions);
        });
    }

    if (isEditOfferForm) {
        createFormChangeHandler(offerForm, {
            selectFields: key => key.match(/^offer|questionnaire/),
            onChange: (changed) => {
                if (offerForm.dataset.draftVersion !== 'true') {
                    formSubmitButton.disabled = !changed;
                }
                const tooltipElement = formSubmitButton.closest('span');
                if (tooltipElement) {
                    tooltipElement.setAttribute('data-tooltip-disabled', changed.toString());
                }
            }
        });
    }

    saveDraftHandler(offerForm);

    function isRadioGroupSatisfied(element) {
        if (!element || element.type !== "radio" || !element.name) {
            return false;
        }
        const group = [...offerForm.querySelectorAll(`input[type="radio"][name="${element.name}"]`)];
        const required = group.some((input) => input.required);
        const checked = group.some((input) => input.checked);
        return !required || checked;
    }

    function toggleControlErrorMessage(element, valid) {
        const formRow = element.closest('.form-group')
        if (!formRow) {
            return;
        }
        const formError = formRow.querySelector(':scope > .form-error[data-group-error-on="required"], :scope > fieldset .form-error[data-group-error-on="required"]');
        if (formError) {
            formError.classList.toggle('is-visible', !(valid || isRadioGroupSatisfied(element) || isCheckboxGroupSatisfied(offerForm, element)))
        }
    }

    function focusFirstInvalidControl() {
        const firstInvalidElement = offerForm.querySelector('.is-invalid-input,[data-invalid="true"]');
        if (!firstInvalidElement) {
            return;
        }
        const closestCard = firstInvalidElement.closest('.form_card');
        const closestCardIndex = Array.from(closestCard.parentElement.children).indexOf(closestCard);
        formPaginator.setPage(closestCardIndex + 1);
        if (firstInvalidElement.nodeName === 'INPUT' && firstInvalidElement.type === 'date') {
            const dateInput = document.getElementById(`${firstInvalidElement.id}_date`);
            dateInput.focus();
        } else if (firstInvalidElement.hasAttribute('data-invalid-group')) {
            const invalidElement = offerForm.querySelector('[data-invalid="true"]');

            if (invalidElement) {
                const focusElement = invalidElement.querySelector('[data-focus-on-invalid-form]');

                if (focusElement) {
                    focusElement.focus();
                }
            } else {
                firstInvalidElement.focus();
            }
        } else {
            firstInvalidElement.focus();
        }
    }

    function updateRegistrationFormFixedListItems() {
        registrationGroupQuestionnaireFieldsList.firstElementChild.classList.toggle('hidden', groupVolunteeringTypeFormHandler.isFamilyGroupSelected() && groupVolunteeringTypeFormHandler.getSelectionCount() === 1);
    }
});

function showAlertWhenFormIsDirty($form) {
    let isFormDirty = false;

    $form.on("input", function () {
        isFormDirty = true;
    });

    $(window).on("beforeunload", function (event) {
        if (isFormDirty) {
            event.preventDefault();
            event.returnValue = '';
        }
    });

    $form.on("submit", function () {
        isFormDirty = false;
    });
}
