import { registerAbideValidator } from "./register_abide_validator";

export function postalCode(element) {
    if (!element.value) {
        return true;
    }
    const pattern = /^\d{2}-?\d{3}$/;

    return pattern.test(element.value);
}

registerAbideValidator("postalCode", postalCode);
