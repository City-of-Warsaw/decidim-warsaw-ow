import { registerAbideValidator } from "./register_abide_validator";

export function checkboxGroupChecked(element, required) {
    if (!required) {
        return true;
    }
    const checkboxGroup = element.closest(".checkbox-group");
    if (!checkboxGroup) {
        return true;
    }
    const minimumSelectedCheckboxes = Number(checkboxGroup.dataset.checkboxGroupCheckedMin) || 1;
    const inputs = [...checkboxGroup.querySelectorAll('input[type="checkbox"]')];
    const selectedCheckboxes = inputs.filter((input) => input.checked);

    return selectedCheckboxes.length >= minimumSelectedCheckboxes;
}

registerAbideValidator("checkboxGroupChecked", checkboxGroupChecked);
