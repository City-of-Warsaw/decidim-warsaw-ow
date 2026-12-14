import { registerAbideValidator } from "./register_abide_validator";

export function maxLengthValidator(element) {
    if (!element.value) {
        return true;
    }
    const maxLength = Number(element.getAttribute("maxlength"));
    if (!maxLength) {
        return true;
    }
    return element.value.length <= maxLength;
}

registerAbideValidator("max_length", maxLengthValidator);
