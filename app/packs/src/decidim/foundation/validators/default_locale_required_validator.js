import FormValidator from "src/decidim/controllers/form_validator/form_validator";
import { registerAbideValidator } from "./register_abide_validator";

/**
 * Require the default-locale value when another locale of the same field has text.
 * An empty current field passes. The required attribute covers the default locale itself.
 * @param {HTMLInputElement|HTMLTextAreaElement} element
 * @returns {boolean}
 */
export function defaultLocaleRequired(element) {
    if (!element.value) {
        return true;
    }
    const tabsContentElement = element.closest(".tabs-content");
    if (!tabsContentElement) {
        return true;
    }
    const localizedElements = [...tabsContentElement.querySelectorAll("input,textarea")];
    const defaultLocaleFormElement = localizedElements.find((item) => item.id.endsWith(`_${Decidim.config.config.default_locale}`));

    return !!defaultLocaleFormElement?.value;
}

/**
 * FormValidator shows every [data-form-error-on] in the form.
 * Keep this message on the panel being validated.
 * Messages for other validator names stay as FormValidator found them.
 * @param {object} formValidator
 */
export function scopeDefaultLocaleRequiredErrors(formValidator) {
    if (!formValidator?.findFormErrorElements || formValidator.defaultLocaleRequiredErrorsScoped) {
        return;
    }

    const findFormErrorElements = formValidator.findFormErrorElements.bind(formValidator);
    formValidator.findFormErrorElements = function(inputElement, failedValidatorNames = []) {
        const errorElements = findFormErrorElements(inputElement, failedValidatorNames);
        if (!failedValidatorNames.includes("default_locale_required")) {
            return errorElements;
        }

        const fieldContainer = inputElement.closest(".tabs-panel") || inputElement.parentElement;
        return errorElements.filter((errorElement) => {
            if (errorElement.getAttribute("data-form-error-on") !== "default_locale_required") {
                return true;
            }
            return Boolean(fieldContainer?.contains(errorElement));
        });
    };
    formValidator.defaultLocaleRequiredErrorsScoped = true;
}

/**
 * Register the rule on every FormValidator instance.
 * Decidim 0.32 runs only validators stored on that instance.
 * @param {Function} FormValidatorClass
 */
export function registerDefaultLocaleRequiredValidator(FormValidatorClass) {
    const prototype = FormValidatorClass?.prototype;
    if (!prototype?.initializeValidator || prototype.defaultLocaleRequiredInstalled) {
        return;
    }

    const initializeValidator = prototype.initializeValidator;
    prototype.initializeValidator = function() {
        if (this.validationOptions?.validators) {
            this.validationOptions.validators.default_locale_required = defaultLocaleRequired;
        }
        scopeDefaultLocaleRequiredErrors(this);
        return initializeValidator.call(this);
    };
    prototype.defaultLocaleRequiredInstalled = true;
}

registerAbideValidator("default_locale_required", defaultLocaleRequired);
registerDefaultLocaleRequiredValidator(FormValidator);
