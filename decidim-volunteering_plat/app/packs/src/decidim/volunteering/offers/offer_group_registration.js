import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';

$(() => {
    const volunteeringTypeGroup = document.getElementById('volunteering-type-group');
    // The generated form id differs between Decidim versions, so find the form from a stable element.
    const registrationForm = volunteeringTypeGroup.closest('form');
    const institutionNameInput = document.getElementById('offer_group_registration_institution_name');
    const institutionFormGroup = document.getElementById('institution-group');
    const formValidator = Stimulus.getControllerForElementAndIdentifier(registrationForm, 'form-validator').formValidator;

    createFormSubmitGuard(registrationForm, { formActionsRoot: '.form-actions' });
    volunteeringTypeGroup.addEventListener('change', handleVolunteeringTypeRadioChange);

    function handleVolunteeringTypeRadioChange(event) {
        institutionNameInput.value = ''
        updateInstitutionNameInput(event.target);
    }

    function updateInstitutionNameInput(volunteeringTypeGroupInput) {
        if (!volunteeringTypeGroupInput) {
            return;
        }
        const required = !familyGroupsSelected(volunteeringTypeGroupInput);
        if (required) {
            institutionNameInput.setAttribute('required', '');
        } else {
            institutionNameInput.removeAttribute('required');
            formValidator.validateSingleInput(institutionNameInput);
        }
        institutionFormGroup.classList.toggle('hidden', !required);
        setRequiredLabelVisibility(institutionNameInput, required);
    }

    function setRequiredLabelVisibility(input, required) {
        const requiredIndicator = input.parentNode.querySelector('.label-required');
        if (!requiredIndicator) {
            return;
        }
        requiredIndicator.classList.toggle('hidden', !required);
    }

    function familyGroupsSelected(input) {
        return input.value === 'family_groups';
    }

    updateInstitutionNameInput(volunteeringTypeGroup.querySelector('input[type="radio"]:checked'));
});
