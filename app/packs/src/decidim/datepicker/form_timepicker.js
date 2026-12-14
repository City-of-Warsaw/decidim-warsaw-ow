/* eslint-disable require-jsdoc */
import generateTimePicker from "src/decidim/datepicker/generate_timepicker";
import { formatInputTime } from "src/decidim/datepicker/datepicker_functions";
import { getDictionary } from "src/decidim/refactor/moved/i18n";
import { bindDateTimePickerValidation, preserveServerValidationError } from "src/decidim/utils/form_util";

export default function formTimePicker(input) {
    if (!input || input.type !== "time") return;

    if (input.closest(".datepicker__timepicker-row")) {
        return;
    }

    const i18nTime = getDictionary("time");
    const i18nTimeHelp = getDictionary("time.formats.help");
    const formats = { time: i18nTime.clock_format || 24 };

    if (!input.id) {
        input.id = "demo-timepicker";
    }

    input.style.display = "none";
    const label = input.closest("label");

    const row = document.createElement("div");
    row.setAttribute("id", `${input.id}_timepicker_row`);
    row.setAttribute("class", "datepicker__timepicker-row");

    const timeColumnWrapper = document.createElement("div");
    timeColumnWrapper.setAttribute("id", `${input.id}_time-column-wrapper`);
    timeColumnWrapper.setAttribute("class", "datepicker__time-column-wrapper");

    row.append(timeColumnWrapper);

    if (label) {
        label.classList.add('datepicker__input-label');
        label.parentElement.insertBefore(row, label)
        timeColumnWrapper.insertBefore(label, timeColumnWrapper.firstChild)
    } else {
        input.after(row);
    }

    const timepickerContainer = generateTimePicker(input, timeColumnWrapper, formats);

    if (input.placeholder) {
        const timeTextInput = timepickerContainer.querySelector(`#${input.id}_time`);
        if (timeTextInput) {
            timeTextInput.placeholder = input.placeholder;
        }
    }

    if (!input.getAttribute("hide_help")) {
        const timeHelpTextContainer = document.createElement("div");
        timeHelpTextContainer.setAttribute("class", "datepicker__help-text-container flex gap-[0.5rem]");

        const helpTextTime = document.createElement("span");
        helpTextTime.setAttribute("class", "help-text datepicker__help-time");
        helpTextTime.innerText = i18nTimeHelp.time_format;

        timeHelpTextContainer.appendChild(helpTextTime);

        timeColumnWrapper.insertBefore(timeHelpTextContainer, timeColumnWrapper.firstElementChild.nextElementSibling);
    }

    if (formats.time === 12) {
        const am = document.getElementById(`period_am_${input.id}`);
        if (am) am.checked = true;
    }

    const form = timepickerContainer.closest("form");

    timepickerContainer.addEventListener("click", (event) => {
        if (!event.target.closest?.(".datepicker__select-clock, .datepicker__reset-clock")) {
            return;
        }
        timepickerContainer.closest(".datepicker__time-column")?.querySelector("input")?.dispatchEvent(new Event("change", { bubbles: true }));
    });

    const inputFieldValue = input.value;
    if (inputFieldValue !== "") {
        const timeInput = document.getElementById(`${input.id}_time`);
        if (timeInput) {
            timeInput.value = formatInputTime(inputFieldValue, formats.time, input);
        }
    }

    const errorScope = input.closest("label") || input.parentElement;
    errorScope.querySelectorAll(".form-error").forEach((error) => {
        const timepickerRow = document.getElementById(`${input.id}_timepicker_row`);
        const timeColumn = timepickerRow?.querySelector(".datepicker__time-column");
        if (timeColumn) {
            const timepickerError = error.cloneNode(true);
            const innerInputId = timeColumn.querySelector("input")?.id;
            if (innerInputId) timepickerError.setAttribute("data-form-error-for", innerInputId);
            timeColumn.parentElement.append(timepickerError);
        }
        error.remove();
    });

    preserveServerValidationError(document.getElementById(`${input.id}_time`));

    bindDateTimePickerValidation(form, input);
}
