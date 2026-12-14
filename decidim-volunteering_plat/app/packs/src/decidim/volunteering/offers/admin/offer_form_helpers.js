import { updateFormValidation as syncFormValidation } from "src/decidim/utils/form_util";

export function hasPresentPositions() {
    const positionsSectionElement = document.querySelector('.offer-positions');
    const positionsEnabledRadioInput = document.getElementById('positions-enabled').querySelector('input[type="radio"][name="offer[positions_enabled]"]:checked');
    const positionsEnabled = positionsEnabledRadioInput && positionsEnabledRadioInput.value === 'true';
    if (!positionsEnabled) {
        return true;
    }
    return !![...positionsSectionElement.querySelectorAll('.offer-position')].length;
}

export function hasPresentTasks() {
    const tasksSectionElement = document.querySelector('.offer-tasks');
    return !![...tasksSectionElement.querySelectorAll('.offer-task')].length;
}

/**
 * A required checkbox group is satisfied when enough boxes with the same name are checked.
 * FormValidator still reports each unchecked required checkbox as invalid on its own.
 * Returns false when the group is not required, so unrelated errors stay visible.
 * The minimum follows FormValidator: the last data-min-required in the group, or 1.
 * @param {HTMLElement|null|undefined} form
 * @param {HTMLElement|null|undefined} element
 * @returns {boolean}
 */
export function isCheckboxGroupSatisfied(form, element) {
    if (!form || element?.type !== "checkbox" || !element.name) {
        return false;
    }

    const group = [...form.querySelectorAll(`input[type="checkbox"][name="${element.name}"]`)];
    if (!group.some((input) => input.required)) {
        return false;
    }

    let minimumRequired = 1;
    group.forEach((input) => {
        const minimumRequiredAttribute = input.getAttribute("data-min-required");
        if (minimumRequiredAttribute) {
            minimumRequired = parseInt(minimumRequiredAttribute, 10);
        }
    });

    return group.filter((input) => input.checked).length >= minimumRequired;
}

export function setLocalizedFieldRequired(element, required) {
    const inputs = element.querySelectorAll('.tabs-panel input,textarea');
    inputs.forEach(input => {
        if (input.id.endsWith(Decidim.config.config.default_locale)) {
            input.required = required;
        }
    });
}

export function togglePositionsRequiredErrorMessage() {
    const positionsSectionElement = document.querySelector('.offer-positions');
    const positionsRootElement = positionsSectionElement.closest('[data-invalid-group]');
    const positionsPresent = hasPresentPositions();
    const requiredErrorMessage = positionsSectionElement.querySelector('.form-error[data-group-error-on="required"]');
    positionsRootElement.setAttribute('data-invalid-group', (!positionsPresent).toString());
    requiredErrorMessage.classList.toggle('is-visible', !positionsPresent);
}

export function toggleTasksRequiredErrorMessage() {
    const tasksSectionElement = document.querySelector('.offer-tasks');
    const tasksRootElement = tasksSectionElement.closest('[data-invalid-group]');
    const tasksPresent = hasPresentTasks();
    const requiredErrorMessage = tasksSectionElement.querySelector('.form-error[data-group-error-on="required"]');
    tasksRootElement.setAttribute('data-invalid-group', (!tasksPresent).toString());
    requiredErrorMessage.classList.toggle('is-visible', !tasksPresent);
}

/**
 * Revalidate controls after required state or visibility changes.
 * Ignore is applied after validation so an existing error can be cleared first.
 * FormValidator skips data-validator-ignore without removing error classes.
 * @param {object} formValidator
 * @param {Array<HTMLElement|null|undefined>} inputs
 * @param {{ ignore?: boolean }} [options]
 */
export function refreshControlValidation(formValidator, inputs, options = {}) {
    if (!formValidator) {
        return;
    }

    const controls = inputs.filter(Boolean);
    controls.forEach((input) => input.removeAttribute("data-validator-ignore"));

    if (!options.ignore) {
        return;
    }

    const validatedGroups = new Set();
    controls.forEach((input) => {
        if (input.type === "checkbox" || input.type === "radio") {
            if (validatedGroups.has(input.name)) {
                return;
            }
            validatedGroups.add(input.name);
        }
        formValidator.validateSingleInput(input);
    });

    controls.forEach((input) => input.setAttribute("data-validator-ignore", ""));
}

export function updateFormValidation(form) {
    syncFormValidation(form);
}
