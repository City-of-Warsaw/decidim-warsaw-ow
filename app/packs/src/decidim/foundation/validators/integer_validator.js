import { registerAbideValidator } from "./register_abide_validator";

export function integerValidator(element) {
    if (!element.value) {
        return true;
    }
    const value = element.valueAsNumber;

    return !isNaN(value) && value % 1 === 0;
}

registerAbideValidator("integer", integerValidator);
