/**
 * Keep account form errors on the control that failed.
 * Decidim 0.32.2 FormValidator selects every [data-form-error-on] in the form,
 * so a later invalid field leaves messages on fields that already passed.
 * @param {object} formValidator
 */
export function scopeAccountFormErrors(formValidator) {
  if (!formValidator?.findFormErrorElements || formValidator.accountErrorScopePatched) {
    return;
  }

  const findAssociatedErrorElements = formValidator.findFormErrorElements.bind(formValidator);

  formValidator.findFormErrorElements = function(inputElement, failedValidatorNames = []) {
    const associatedErrorElements = findAssociatedErrorElements(inputElement);

    if (!failedValidatorNames.length) {
      return associatedErrorElements;
    }

    const generalErrorElements = associatedErrorElements.filter((errorElement) => !errorElement.hasAttribute("data-form-error-on"));
    const specificErrorElements = associatedErrorElements.filter((errorElement) => {
      return failedValidatorNames.includes(errorElement.getAttribute("data-form-error-on"));
    });

    return [...generalErrorElements, ...specificErrorElements];
  };

  formValidator.accountErrorScopePatched = true;
}
