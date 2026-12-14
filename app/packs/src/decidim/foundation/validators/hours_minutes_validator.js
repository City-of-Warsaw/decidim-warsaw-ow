import { registerAbideValidator } from "./register_abide_validator";

export function hoursMinutesValidator(element) {
    if (!element.value) {
        return true;
    }
    const pattern = /^(0[0-9]|1[0-9]|2[0-3]):[0-5][0-9]$/;

    return pattern.test(element.value);
}

registerAbideValidator("hoursMinutes", hoursMinutesValidator);
