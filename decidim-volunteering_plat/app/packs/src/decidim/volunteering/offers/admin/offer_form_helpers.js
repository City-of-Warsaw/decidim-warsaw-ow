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
    const requiredErrorMessage = positionsSectionElement.querySelector('.form-error[data-form-error-on="required"]');
    positionsRootElement.setAttribute('data-invalid-group', (!positionsPresent).toString());
    requiredErrorMessage.classList.toggle('is-visible', !positionsPresent);
}

export function toggleTasksRequiredErrorMessage() {
    const tasksSectionElement = document.querySelector('.offer-tasks');
    const tasksRootElement = tasksSectionElement.closest('[data-invalid-group]');
    const tasksPresent = hasPresentTasks();
    const requiredErrorMessage = tasksSectionElement.querySelector('.form-error[data-form-error-on="required"]');
    tasksRootElement.setAttribute('data-invalid-group', (!tasksPresent).toString());
    requiredErrorMessage.classList.toggle('is-visible', !tasksPresent);
}

export function updateFormValidation() {
    $('#offer-form').foundation('_reflow');
}