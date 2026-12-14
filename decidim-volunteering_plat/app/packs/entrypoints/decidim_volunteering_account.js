import "entrypoints/decidim_volunteering_account.scss";
import createDynamicFields from "src/decidim/admin/dynamic_fields.component"
import { scopeAccountFormErrors } from "src/decidim/volunteering/account/form_errors"
import { getDictionary } from "src/decidim/refactor/moved/i18n";

// ID Type Selector functionality
document.addEventListener("DOMContentLoaded", function() {
  const allRadios = document.querySelectorAll('input[type="radio"][name="user[id_type]"]');
  const idFields = document.querySelectorAll('.id-field');
  const form = document.querySelector('form.account-form');
  const messages = getDictionary("knownLanguages");

  const applyAccountFormErrorScope = () => {
    if (!form || typeof Stimulus === "undefined") {
      return;
    }

    scopeAccountFormErrors(Stimulus.getControllerForElementAndIdentifier(form, "form-validator")?.formValidator);
  };

  applyAccountFormErrorScope();
  setTimeout(applyAccountFormErrorScope, 0);

  // Function to determine which ID type should be selected based on existing data
  function determineInitialIdType() {
    // First check if there's already a radio button selected
    const alreadyChecked = document.querySelector('input[name="user[id_type]"]:checked');
    if (alreadyChecked) {
      return alreadyChecked.value;
    }
    
    // If no radio is selected, determine based on which field has data
    const peselInput = document.querySelector('input[name="user[pesel]"]');
    const passportInput = document.querySelector('input[name="user[passport_number]"]');
    const residenceCardInput = document.querySelector('input[name="user[residence_card_number]"]');
    
    if (peselInput && peselInput.value.trim() !== '') {
      return 'pesel';
    } else if (passportInput && passportInput.value.trim() !== '') {
      return 'passport';
    } else if (residenceCardInput && residenceCardInput.value.trim() !== '') {
      return 'residence_card';
    }
    return null; // No ID type selected by default
  }
  
  // Function to handle radio change - only show/hide fields, don't clear values
  function handleRadioChange(focusInput = true) {
    const checkedRadio = document.querySelector('input[name="user[id_type]"]:checked');
    
    // Hide all id-field elements but keep their values
    idFields.forEach(field => {
      field.style.display = 'none';
    });
    
    // Show the matching field
    if (checkedRadio) {
      const matchingField = document.querySelector(`[data-id-type="${checkedRadio.value}"]`);

      idFields.forEach(field => {
        const fieldType = field.getAttribute('data-id-type');
        const input = field.querySelector('input');

        input.required = fieldType === checkedRadio.value;
        if (fieldType !== checkedRadio.value) {
          input.setAttribute('data-validator-ignore', '');
          input.classList.remove('is-invalid-input');
          input.removeAttribute('aria-invalid');
          input.removeAttribute('data-invalid');
          input.removeAttribute('aria-describedby');
          field.querySelectorAll('.is-invalid-label').forEach((labelElement) => {
            labelElement.classList.remove('is-invalid-label');
          });
          field.querySelectorAll('.form-error').forEach((errorElement) => {
            errorElement.classList.remove('is-visible');
          });
        } else {
          input.removeAttribute('data-validator-ignore');
        }
      })
      if (matchingField) {
        matchingField.style.display = 'block';
        // Focus on the input field
        const input = matchingField.querySelector('input');
        if (input && focusInput) {
          setTimeout(() => input.focus(), 100);
        }
      }
    }
  }
  
  // Function to clear non-selected ID fields before form submission
  function clearNonSelectedFields() {
    const checkedRadio = document.querySelector('input[name="user[id_type]"]:checked');
    
    if (checkedRadio) {
      idFields.forEach(field => {
        const fieldType = field.getAttribute('data-id-type');
        if (fieldType !== checkedRadio.value) {
          const input = field.querySelector('input');
          if (input) {
            input.value = ''; // Clear non-selected fields before submission
            input.setAttribute('data-validator-ignore', '');
            input.required = false;
          }
        }
      });
    }
  }
  
  // Add event listeners to all radio buttons
  allRadios.forEach(radio => {
    radio.addEventListener('change', handleRadioChange);
  });
  
  // Add form submission handler to clear non-selected fields
  if (form) {
    form.addEventListener('submit', clearNonSelectedFields);
  }
  
  // Initialize - set the correct radio button based on existing data
  const initialIdType = determineInitialIdType();
  if (initialIdType) {
    const radioToCheck = document.querySelector(`input[name="user[id_type]"][value="${initialIdType}"]`);
    if (radioToCheck && !radioToCheck.checked) {
      radioToCheck.checked = true;
    }
  }

  const live = document.getElementById('langLive');
  function announce(msg) {
    live.textContent = '';
    requestAnimationFrame(() => { live.textContent = msg; });
  }
  
  // Run the handler to show the appropriate field
  handleRadioChange(false);

    createDynamicFields({
        placeholderId: 'language-id',
        wrapperSelector: '.offer__languages',
        fieldSelector: '.offer__languages-list-item',
        containerSelector: ".offer__languages-list",
        addFieldButtonSelector: "#add-language-btn",
        removeFieldButtonSelector: ".remove-language-btn",
        onAddField: (field) => {
          announce(messages.languageRowAdded);
          const firstSelectElement = field[0].querySelector('select');
          firstSelectElement.focus();
        },
        onRemoveField: (field) => {
            $(field).find('select').each((index, item) => item.setAttribute('data-validator-ignore', ''));
            announce(messages.languageRowRemoved);
            field.remove();
        }
    });
});
