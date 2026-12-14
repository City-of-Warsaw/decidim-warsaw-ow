import { registerAbideValidator } from "./register_abide_validator";

export function phoneValidator(element) {
    if (!element.value) {
        return true;
    }
    const pattern = /^(?:\+\d[\d ]{0,13}|\d[\d ]{0,14})$/;

    return pattern.test(element.value);
}

registerAbideValidator("phone", phoneValidator);
