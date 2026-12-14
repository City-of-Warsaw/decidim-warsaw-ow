import { registerAbideValidator } from "./register_abide_validator";

export function krsValidator(element) {
    if (!element.value) {
        return true;
    }
    const pattern = /^\d{10}$/;

    return pattern.test(element.value);
}

registerAbideValidator("krs", krsValidator);
