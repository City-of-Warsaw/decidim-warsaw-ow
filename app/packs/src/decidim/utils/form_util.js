import { dateValidator } from "src/decidim/foundation/validators/date_validator";
import { hoursMinutesValidator } from "src/decidim/foundation/validators/hours_minutes_validator";

const DATE_TIME_VALIDATORS = {
    date: dateValidator,
    hoursMinutes: hoursMinutesValidator
};

export function fixTranslatableFieldTab(element = document) {
    element.querySelectorAll('.tabs-title a[role="tab"]')
      .forEach(tab => {
          const panelId = tab.href.split('#')[1];
          if (panelId) {
            tab.setAttribute('aria-controls', tab.href.split('#')[1])
          }
      });
}

export const updateRepeatableFieldTabIds = (rootElement) => {
    rootElement.querySelectorAll('.tabs a').forEach(link => {
        const id = link.hash.slice(1);
        const panel = rootElement.querySelector(`#${id}`);
        link.setAttribute('aria-controls', id);
        panel.setAttribute('aria-labelledby', link.id);
    })
}

const FORM_CONTROL_SELECTOR = 'input:not([type="submit"]), textarea, select';

/**
 * Attach controls created after FormValidator connected so they participate
 * in live validation and validateEntireForm.
 * @param {HTMLFormElement|HTMLElement|null} form
 */
export function syncFormValidatorInputs(form) {
    if (!(form instanceof HTMLFormElement) || typeof Stimulus === "undefined") {
        return;
    }

    const formValidator = Stimulus.getControllerForElementAndIdentifier(form, "form-validator")?.formValidator;
    if (!formValidator) {
        return;
    }

    const currentInputs = Array.from(form.querySelectorAll(FORM_CONTROL_SELECTOR)).filter((input) => input.isConnected);
    const knownInputs = new Set(formValidator.inputElements || []);
    const { liveValidate, validateOnBlur, validateOn, a11yAttributes } = formValidator.validationOptions;

    currentInputs.forEach((inputElement) => {
        if (knownInputs.has(inputElement)) {
            return;
        }

        if (a11yAttributes) {
            formValidator.addAccessibilityAttributes(inputElement);
        }

        if (validateOn === "fieldChange") {
            inputElement.addEventListener("change", (changeEvent) => {
                formValidator.validateSingleInput(changeEvent.target);
            });
        }

        if (liveValidate) {
            inputElement.addEventListener("input", (inputEvent) => {
                formValidator.validateSingleInput(inputEvent.target);
            });
        }

        if (validateOnBlur) {
            inputElement.addEventListener("blur", (blurEvent) => {
                formValidator.validateSingleInput(blurEvent.target);
            });
        }
    });

    formValidator.inputElements = currentInputs;
}

/**
 * Validate the visible date and time inputs created by the picker.
 * The native input stays in the form for submission and is left out of client validation.
 * @param {HTMLFormElement|null} form
 * @param {HTMLInputElement|null} sourceInput
 */
export function bindDateTimePickerValidation(form, sourceInput) {
    if (sourceInput) {
        sourceInput.setAttribute("data-validator-ignore", "");
    }

    if (form instanceof HTMLFormElement && typeof Stimulus !== "undefined") {
        const formValidator = Stimulus.getControllerForElementAndIdentifier(form, "form-validator")?.formValidator;
        if (formValidator?.validationOptions?.validators) {
            Object.assign(formValidator.validationOptions.validators, DATE_TIME_VALIDATORS);
        }
    }

    syncFormValidatorInputs(form);
}

/**
 * Keep a server-rendered picker error until the user changes the visible value.
 * FormValidator drops is-visible when the formatted value passes client checks,
 * then dispatches valid.formvalidator.
 * @param {HTMLInputElement|null|undefined} visibleInput
 */
export function preserveServerValidationError(visibleInput) {
    if (!(visibleInput instanceof HTMLInputElement) || !visibleInput.id) {
        return;
    }

    const serverErrors = [...document.querySelectorAll(`[data-form-error-for="${visibleInput.id}"]`)]
        .filter((error) => error.classList.contains("is-visible"));

    if (serverErrors.length === 0) {
        return;
    }

    const initialValue = visibleInput.value;
    const showServerError = () => {
        serverErrors.forEach((error) => error.classList.add("is-visible"));
        visibleInput.classList.add("is-invalid-input");
        visibleInput.setAttribute("aria-invalid", "true");
    };

    showServerError();

    const restoreServerError = () => {
        if (visibleInput.value !== initialValue) {
            visibleInput.removeEventListener("valid.formvalidator", restoreServerError);
            return;
        }

        showServerError();
    };

    visibleInput.addEventListener("valid.formvalidator", restoreServerError);
}

/**
 * Refresh the form validator after dynamic fields are added or removed.
 * @param {HTMLFormElement|HTMLElement|null} form
 */
export function updateFormValidation(form) {
    const formElement = form instanceof HTMLFormElement ? form : document.getElementById("offer-form");
    syncFormValidatorInputs(formElement);
}