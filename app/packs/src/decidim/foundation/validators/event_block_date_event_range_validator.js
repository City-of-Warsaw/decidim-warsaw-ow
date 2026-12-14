import { parseIsoDateAsLocal, setEndOfDay, setStartOfDay } from "../../utils/date_util";
import { registerAbideValidator } from "./register_abide_validator";

export function eventBlockDateEventRangeValidator(element) {
    const eventForm = element.closest("form");
    const datepickerContainer = element.closest(".event-block__date");
    if (!eventForm || !datepickerContainer) {
        return true;
    }
    const eventStartAtInputValue = eventForm.querySelector('input[name*="offer_event[start_date]"]')?.value;
    const eventEndAtInputValue = eventForm.querySelector('input[name*="offer_event[end_date]"]')?.value;
    const currentEventBlockDateInputValue = datepickerContainer.querySelector('input[id*="_at_date"]')?.value;
    const currentEventBlockTimeInputValue = datepickerContainer.querySelector('input[id*="_at_time"]')?.value;

    if (!currentEventBlockDateInputValue || !currentEventBlockTimeInputValue || !eventStartAtInputValue || !eventEndAtInputValue) {
        return true;
    }

    const eventStartDate = parseIsoDateAsLocal(eventStartAtInputValue);
    const eventEndDate = parseIsoDateAsLocal(eventEndAtInputValue);
    const hiddenBlockInput = datepickerContainer.querySelector("label input");
    if (!eventStartDate || !eventEndDate || !hiddenBlockInput?.value) {
        return true;
    }

    const currentBlockDate = new Date(hiddenBlockInput.value);
    if (Number.isNaN(currentBlockDate.getTime())) {
        return true;
    }

    return currentBlockDate >= setStartOfDay(eventStartDate) && currentBlockDate <= setEndOfDay(eventEndDate);
}

registerAbideValidator("event_block_date_event_range", eventBlockDateEventRangeValidator);
