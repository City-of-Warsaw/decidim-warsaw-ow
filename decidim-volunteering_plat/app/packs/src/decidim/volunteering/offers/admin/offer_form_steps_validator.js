export function isCurrentStepValid(rootElement) {
    const form = rootElement.closest('form');
    const formValidator = Stimulus.getControllerForElementAndIdentifier(form, 'form-validator').formValidator;
    const selectors = ['input', 'textarea', 'select'].map(selector => `${selector}:not([hidden])[aria-invalid="true"]`);
    const elements = [...rootElement.querySelectorAll('input,textarea,select')].filter((element) => {
        return element.type !== "hidden" && !element.disabled && !element.hasAttribute("data-validator-ignore");
    });
    elements.forEach(element => formValidator.validateSingleInput(element));
    selectors.push('[data-invalid-group="true"] button[data-focus-on-invalid-form]')
    const focusableElements = [...rootElement.querySelectorAll(selectors.join(','))].filter(element => {
        const translatableField = isTranslatableField(element);
        if (translatableField) {
            return getTranslatableFields(element).some(element => isElementVisible(element));
        }
        return isElementVisible(element);
    });

    if (focusableElements.length) {
        const tabPanel = isTranslatableField(focusableElements[0]);
        if (tabPanel) {
            const labelLinkElement = document.getElementById(tabPanel.getAttribute('aria-labelledby'))
            if( labelLinkElement) {
                labelLinkElement.click();
            }
        }
        focusableElements[0].focus();
        return false;
    }

    return true;
}

function isElementVisible(element) {
    return element.style.display !== 'none'
        && !element.classList.contains('hidden')
        && !element.classList.contains('!hidden')
        && !element.closest('.hidden')
        && !element.closest('[style*="display: none"]')
        && !element.closest('[aria-hidden="true"]')
}

function getTranslatableFields(element) {
    const tabsContent = element.closest('.tabs-content');
    return [...tabsContent.querySelectorAll('input,textarea')];
}

function isTranslatableField(element) {
    return element.closest('.tabs-panel');
}
