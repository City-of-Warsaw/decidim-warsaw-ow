import { checkboxGroupChecked } from "src/decidim/foundation/validators/checkbox_group_checked";
import { dateValidator } from "src/decidim/foundation/validators/date_validator";
import { eventBlockDateEventRangeValidator } from "src/decidim/foundation/validators/event_block_date_event_range_validator";
import { eventBlockDateRangeValidator } from "src/decidim/foundation/validators/event_block_date_range_validator";
import { eventBlockOverlapValidator } from "src/decidim/foundation/validators/event_block_overlap_validator";
import { hoursMinutesValidator } from "src/decidim/foundation/validators/hours_minutes_validator";
import { integerValidator } from "src/decidim/foundation/validators/integer_validator";
import { maxLengthValidator } from "src/decidim/foundation/validators/max_length_validator";
import { phoneValidator } from "src/decidim/foundation/validators/phone_validator";
import { positiveNumberValidator } from "src/decidim/foundation/validators/positive_number_validator";
import { isCheckboxGroupSatisfied } from "src/decidim/volunteering/offers/admin/offer_form_helpers";

const offerFormValidators = {
    checkboxGroupChecked,
    date: dateValidator,
    event_block_date_event_range: eventBlockDateEventRangeValidator,
    event_block_date_range: eventBlockDateRangeValidator,
    event_block_overlap: eventBlockOverlapValidator,
    hoursMinutes: hoursMinutesValidator,
    integer: integerValidator,
    max_length: maxLengthValidator,
    phone: phoneValidator,
    positive_number: positiveNumberValidator
};

/**
 * Custom data-validator rules still apply after a checkbox group meets its minimum.
 * A missing validator name is ignored, matching FormValidator.
 * @param {object} formValidator
 * @param {HTMLInputElement} inputElement
 * @returns {boolean}
 */
function customValidatorsPass(formValidator, inputElement) {
    const validatorAttribute = inputElement.getAttribute("data-validator");
    if (!validatorAttribute) {
        return true;
    }

    const isRequiredInput = inputElement.hasAttribute("required");
    return validatorAttribute.split(" ").every((validatorName) => {
        const validator = formValidator.validationOptions.validators[validatorName];
        return !validator || validator(inputElement, isRequiredInput, inputElement.parentElement);
    });
}

/**
 * FormValidator marks every unchecked required radio or checkbox as invalid.
 * A group is valid when the required number of options is selected.
 * The invalid event is already dispatched before this wrapper returns.
 * @param {object} formValidator
 */
function patchRadioGroupValidation(formValidator) {
    if (formValidator.radioGroupValidationPatched) {
        return;
    }

    const validateSingleInput = formValidator.validateSingleInput.bind(formValidator);
    formValidator.validateSingleInput = function(inputElement) {
        const valid = validateSingleInput(inputElement);
        if (inputElement?.type === "radio" && inputElement.name && formValidator.validateRadioGroup(inputElement.name)) {
            formValidator.removeRadioGroupErrorClasses(inputElement.name);
            return true;
        }
        if (inputElement?.type === "checkbox" && isCheckboxGroupSatisfied(formValidator.element, inputElement) && customValidatorsPass(formValidator, inputElement)) {
            formValidator.removeCheckboxGroupErrorClasses(inputElement.name);
            return true;
        }
        return valid;
    };
    formValidator.radioGroupValidationPatched = true;
}

/**
 * Register offer-form validators on a FormValidator instance.
 * Decidim only runs validators stored on that instance.
 * @param {object} formValidator
 */
export function registerOfferFormValidators(formValidator) {
    if (!formValidator?.validationOptions?.validators) {
        return;
    }
    Object.assign(formValidator.validationOptions.validators, offerFormValidators);
    patchRadioGroupValidation(formValidator);
}
