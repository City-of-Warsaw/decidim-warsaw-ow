import FormValidator from "src/decidim/controllers/form_validator/form_validator"

// Decidim 0.32 checks the `required` attribute of a radio or checkbox group on the first input only, so a
// required group with any other option selected fails on submit. The group requirement is already checked by
// validateRadioGroup and validateCheckboxGroup, so the per-input check is skipped. Other inputs keep the gem logic.
const checkIfInputRequired = FormValidator.prototype.checkIfInputRequired;

FormValidator.prototype.checkIfInputRequired = function(inputElement) {
  if (inputElement?.type === "radio" || inputElement?.type === "checkbox") {
    return true;
  }
  return checkIfInputRequired.call(this, inputElement);
};
