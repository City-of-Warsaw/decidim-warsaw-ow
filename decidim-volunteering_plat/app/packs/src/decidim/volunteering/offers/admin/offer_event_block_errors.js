/**
 * Copy a validator message onto a date or time input.
 * data-form-error-on stays, so the message is shown only when that validator fails.
 * @param {HTMLElement} errorElement
 * @param {HTMLInputElement} input
 * @returns {HTMLElement|null}
 */
export function linkBlockFieldError(errorElement, input) {
    if (!errorElement || !input?.id) {
        return null;
    }

    const linkedError = errorElement.cloneNode(true);
    linkedError.setAttribute("data-form-error-for", input.id);
    return linkedError;
}
