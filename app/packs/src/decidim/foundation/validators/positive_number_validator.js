import { registerAbideValidator } from "./register_abide_validator";

export function positiveNumberValidator(element) {
    if (!element.value) {
        return true;
    }
    const value = element.valueAsNumber;

    return !isNaN(value) && value > 0;
}

registerAbideValidator("positive_number", positiveNumberValidator);
