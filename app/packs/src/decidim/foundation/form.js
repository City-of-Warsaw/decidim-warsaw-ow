/**
 * Revalidate the other locales of a translated field after the default locale changes.
 * Filling or clearing the default language has to update the message on the visible locale.
 * @param {HTMLElement} element
 */
export function localizedFormControlValidation(element) {
    const defaultLocale = Decidim.config.config.default_locale;
    if (!element?.id?.endsWith(`_${defaultLocale}`)) {
        return;
    }

    const form = element.closest("form");
    const tabsContentElement = element.closest(".tabs-content");
    if (!form || !tabsContentElement || typeof Stimulus === "undefined") {
        return;
    }

    const formValidator = Stimulus.getControllerForElementAndIdentifier(form, "form-validator")?.formValidator;
    if (!formValidator?.validateSingleInput) {
        return;
    }

    tabsContentElement.querySelectorAll("input, textarea").forEach((control) => {
        if (control !== element && !control.disabled) {
            formValidator.validateSingleInput(control);
        }
    });
}
