import FormValidator from "src/decidim/controllers/form_validator/form_validator"

// WUM-2852: Decidim 0.32 replaced Foundation Abide with FormValidator, which runs only the validators stored on
// each instance. Validators registered here are added only to forms marked with data-custom-validators
// (registration, offer and event application, offer and event creation, volunteer profile, institution), so
// data-validator rules work there again.
const formValidators = {};
const initializeValidator = FormValidator.prototype.initializeValidator;

FormValidator.prototype.initializeValidator = function() {
    if (this.validationOptions?.validators && this.element.matches("[data-custom-validators]")) {
        Object.entries(formValidators).forEach(([name, validator]) => {
            this.validationOptions.validators[name] ??= validator;
        });
    }
    return initializeValidator.call(this);
};

/**
 * Registers a field validator for FormValidator and, where it is still loaded, Foundation Abide.
 * @param {string} name
 * @param {Function} validator called with (element, required, parentElement)
 */
export function registerAbideValidator(name, validator) {
    formValidators[name] = validator;

    const foundation = typeof Foundation === "undefined" ? undefined : Foundation;
    if (!foundation?.Abide?.defaults?.validators) {
        return;
    }

    foundation.Abide.defaults.validators[name] = ($element, required, parent) => {
        const element = $element?.jquery ? $element[0] : $element;
        const parentElement = parent?.jquery ? parent[0] : parent;
        return validator(element, required, parentElement);
    };
}
