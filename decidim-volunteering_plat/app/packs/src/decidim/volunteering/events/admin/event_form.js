import {createRegistrationFormPreview} from "./registration_form_preview";
import {createLocationMapPreview} from "src/decidim/location_map_preview";
import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';

$(() => {

    const MAX_ADDITIONAL_CATEGORIES = 2;
    const eventForm = document.getElementById('event-form');
    const locationTypeElement = document.getElementById('location-type-dropdown');
    const locationTypeWrapperElement = document.getElementById('location-type-select-wrapper');
    const registrationMethodElement = document.getElementById('registration-method-radio-group');
    const exactAddressGroup = document.getElementById('exact-address');

    const locationTypeFormGroups = document.querySelectorAll('[data-location-type]');
    const registrationMethodFormGroups = document.querySelectorAll('[data-registration-method]');

    const mainCategoryDropdown = document.getElementById('main-category-dropdown');
    const categoriesContainer = document.getElementById('panel-categories')
    const additionalCategoriesCheckboxes = [...categoriesContainer.querySelectorAll('input[type="checkbox"]')];

    const checkedRegistrationMethodElement = [...registrationMethodElement.querySelectorAll('input')].find(input => input.checked);
    const inPersonCheckbox = document.getElementById('event_format_type_in_person');

    const districtsGroup = document.querySelector('[data-location-type="districts"]');
    const districtCheckboxes = [...districtsGroup.querySelectorAll('input[type="checkbox"]')].slice(1);
    const selectAllDistrictsCheckbox = document.getElementById('event_districts_all');

    const recipientsGroup = document.getElementById('event-recipients')
    const minimumAgeContainer = document.getElementById('minimum-age');

    const questionnaireQuestionsContainer = document.querySelector('.questionnaire-questions');
    const registrationFormPreviewBuilder = createRegistrationFormPreview(questionnaireQuestionsContainer);

    const registrationFormPreviewTrigger = document.getElementById('registration-form-preview-btn');

    const formCreatorBar = document.querySelector('.form-creator-bar');
    const fixedFieldsList = document.getElementById('fixed-fields-list');
    const fixedFieldsPreview = document.getElementById('fixed-fields');

    const eventStartDateInput = document.getElementById('event_event_start_date');
    const eventEndDateInput = document.getElementById('event_event_end_date');
    const eventRegistrationStartDateInput = document.getElementById('event_registration_start_date');
    const eventRegistrationEndDateInput = document.getElementById('event_registration_end_date');

    createFormSubmitGuard(eventForm, { formActionsRoot: '.form-actions' });
    const initialEventData = new Map()

    setInitialData();
    updateDistrictsValidators();
    updateExactAddressValidators();

    createLocationMapPreview({
        mapControllerId: 'location-preview-map',
        previewDialogId: 'location-map-dialog',
        previewDialogTriggerSelector: '#show-location-preview-btn',
        locationNotFoundDialogId: 'location-not-found-dialog',
        streetInputSelector: '#event_street_name',
        buildingNumberInputSelector: '#event_building_no',
        postalCodeInputSelector: '#event_postal_code',
        cityInputSelector: '#event_city',
        districtSelector: '#event_district',
        dataMismatchMessageSelector: '#location-data-mismatch-message'
    });

    if (registrationFormPreviewTrigger) {
         registrationFormPreviewTrigger.addEventListener('click', () => {
            registrationFormPreviewBuilder.update()
        });
    }

    setDatePickersAvailableDates();
    updateFixedFieldsList(fixedFieldsList);
    updateFixedFieldsList(fixedFieldsPreview);
    updateAgeSectionVisibility(getSelectedRecipient());

    recipientsGroup.addEventListener('change', (e) => {
        updateFixedFieldsList(fixedFieldsList);
        updateFixedFieldsList(fixedFieldsPreview);
        setRegistrationFormCreatorVisibility();
        updateAgeSectionVisibility(e.target);
    })

    districtsGroup.addEventListener('change', (event) => {
        if (event.target === selectAllDistrictsCheckbox) {
            districtCheckboxes.forEach(input => input.checked = event.target.checked);
            return
        }
        const checkedCheckboxes = [...districtCheckboxes].filter(input => input.checked);
        selectAllDistrictsCheckbox.indeterminate = checkedCheckboxes.length && checkedCheckboxes.length < districtCheckboxes.length
        selectAllDistrictsCheckbox.checked = checkedCheckboxes.length && districtCheckboxes.length
    })

    inPersonCheckbox.addEventListener('change', () => {
        locationTypeWrapperElement.classList.toggle('hidden', !inPersonCheckbox.checked);
        setLocationGroupVisible(inPersonCheckbox.checked ? locationTypeElement.value : '');
    });

    if (checkedRegistrationMethodElement) {
        setRegistrationMethodGroupVisibility(checkedRegistrationMethodElement.value);
    }

    locationTypeElement.addEventListener('change', event => setLocationGroupVisible(event.target.value));
    registrationMethodElement.addEventListener('change', event => {
        setRegistrationFormCreatorVisibility()
        setRegistrationMethodGroupVisibility(event.target.value)
    });

    mainCategoryDropdown.addEventListener('change', e => {
        updateAdditionalCategorySelectionAndState(e.target.value);
    });

    categoriesContainer.addEventListener('change', e => {
        updateCategoriesSelectionEnabled();
    });

    function canSelectCategories() {
      return additionalCategoriesCheckboxes.filter(input => input.checked).length < MAX_ADDITIONAL_CATEGORIES;
    }

    function updateCategoriesSelectionEnabled() {
      additionalCategoriesCheckboxes.forEach(input => !input.checked && (input.disabled = !canSelectCategories() || input.value === mainCategoryDropdown.value));
    }

    function updateAgeSectionVisibility(input) {
        const volunteerSelected = input && input.value === 'vplat_volunteer';
        const ageInputs = minimumAgeContainer.querySelectorAll('input[type="radio"]');
        
        if (volunteerSelected) {
            minimumAgeContainer.classList.remove('hidden');
            ageInputs.forEach(input => input.required = true);
        } else {
            minimumAgeContainer.classList.add('hidden');
            ageInputs.forEach(input => input.required = false);
        }
    }

    function setLocationGroupVisible(locationType) {
        locationTypeFormGroups.forEach(node => {
            const visible = node.dataset.locationType === locationType;
            if (visible && inPersonCheckbox.checked) {
                node.classList.remove('hidden')
            } else {
                node.classList.add('hidden')
            }
        })
        if (inPersonCheckbox.checked) {
            locationTypeElement.setAttribute('required', '')
        } else {
            locationTypeElement.removeAttribute('required')
        }
        updateDistrictsValidators();
        updateExactAddressValidators();
    }

    function setRegistrationFormCreatorVisibility() {
        const internalRegistrationMethodSelected = Array.from(registrationMethodElement.querySelectorAll('input')).some(input => input.value === 'decidim_form' && input.checked);
        const isSelectedRecipient = Array.from(recipientsGroup.querySelectorAll('input')).some(input => input.checked);
        formCreatorBar.classList.toggle('visible', internalRegistrationMethodSelected && isSelectedRecipient);
    }

    function setRegistrationMethodGroupVisibility(registrationMethod) {
        if (!registrationMethod) {
            return;
        }
        registrationMethodFormGroups.forEach(node => {
            const registrationMethods = node.dataset.registrationMethod.split(',');
            const visible = registrationMethods.indexOf(registrationMethod) !== -1;
            const inputElement = node.querySelector('input');
            if (visible) {
                node.classList.remove('hidden')
                inputElement.removeAttribute('data-validator-ignore');
            } else {
                node.classList.add('hidden')
                inputElement.setAttribute('data-validator-ignore', '');
            }
        })
    }

    function updateAdditionalCategorySelectionAndState(mainCategory) {
        additionalCategoriesCheckboxes.forEach(input => {
            const mainCategoryChecked = input.value === mainCategory
            if (mainCategoryChecked) {
                input.checked = false
            }

            input.disabled = mainCategoryChecked;
        })
    }

    function setDatePickersAvailableDates() {
        const datePickerRows = document.querySelectorAll('.datepicker__datepicker-row');
        datePickerRows.forEach(row => {
            const parent = row.parentNode;
            const dateInput = parent.querySelector('label input');
            setDatepickerAvailableDates(dateInput, parent);
        })
    }

    function setDatepickerAvailableDates(input, dateGroup) {
        const wcDatePicker = dateGroup.querySelector('wc-datepicker');
        wcDatePicker.disableDate = (datePickerDate) => {
            const initialDate = new Date(initialEventData.get(input.id))
            const today = new Date();
            today.setHours(0, 0, 0, 0)
            initialDate.setHours(23, 59, 59, 999);
            datePickerDate.setHours(23, 59, 59, 999);
            if (!isNaN(initialDate.getTime())) {
                return datePickerDate.getTime() !== initialDate.getTime() && datePickerDate.getTime() < today.getTime();
            }
            return datePickerDate.getTime() < today.getTime()
        }
    }

    function updateFixedFieldsList(rootElement) {
        const selectedRecipient = getSelectedRecipient()
        if (!selectedRecipient) {
            return;
        }
        const items = rootElement.querySelectorAll('[data-visible-for]');
        items.forEach(item => item.classList.toggle('hidden', selectedRecipient.value !== item.dataset.visibleFor))
    }

    function getSelectedRecipient() {
        return [...recipientsGroup.querySelectorAll('input')].find(input => input.checked)
    }

    function setInitialData() {
        [eventStartDateInput, eventEndDateInput, eventRegistrationStartDateInput, eventRegistrationEndDateInput].forEach(input => {
            initialEventData.set(input.id, input.value)
        })
    }

    function updateDistrictsValidators() {
        const isRequired = locationTypeElement.value === 'districts' && inPersonCheckbox.checked;
        districtCheckboxes.forEach(input => input.required = isRequired);
        selectAllDistrictsCheckbox.required = isRequired;
    }

    function updateExactAddressValidators() {
        const isRequired = locationTypeElement.value === 'exact_address' && inPersonCheckbox.checked;
        const controls = exactAddressGroup.querySelectorAll('input[required],select[required]');
        controls.forEach(control => {
            isRequired ? control.removeAttribute('data-validator-ignore') : control.setAttribute('data-validator-ignore', '');
        });
    }
})
