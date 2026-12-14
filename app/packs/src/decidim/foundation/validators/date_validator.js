import { registerAbideValidator } from "./register_abide_validator";

const dateFormatPattern = /^\d{2}\/\d{2}\/\d{4}$/;

export function dateValidator(element) {
    if (!element.value) {
        return true;
    }
    if (!dateFormatPattern.test(element.value)) {
        return false;
    }
    const date = element.value.split("/").reverse().join("-");
    const parsedDate = new Date(date);

    if (isNaN(parsedDate.getTime())) {
        return false;
    }

    return parsedDate.toISOString().split("T")[0] === date;
}

registerAbideValidator("date", dateValidator);
