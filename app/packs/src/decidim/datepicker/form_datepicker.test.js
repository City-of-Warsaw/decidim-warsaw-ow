jest.mock("wc-datepicker/dist/loader", () => ({
    defineCustomElements: jest.fn()
}));

jest.mock("src/decidim/refactor/moved/i18n", () => ({
    getDictionary: () => ({
        order: "dmy",
        separator: "/",
        date_format: "dd/mm/yyyy",
        clock_format: 24,
        time_format: "hh:mm"
    })
}), { virtual: true });

jest.mock("src/decidim/datepicker/datepicker_functions", () => ({
    formatInputDate: (value) => value,
    formatInputTime: (value) => value
}), { virtual: true });

jest.mock("src/decidim/datepicker/generate_datepicker", () => ({
    __esModule: true,
    default: (input, row) => {
        const dateColumn = global.document.createElement("div");
        dateColumn.className = "datepicker__date-column";

        const date = global.document.createElement("input");
        date.id = `${input.id}_date`;
        date.type = "text";
        date.setAttribute("data-validator", "date");
        if (input.hasAttribute("required")) {
            date.required = true;
        }
        dateColumn.appendChild(date);

        const container = global.document.createElement("div");
        container.className = "datepicker__container";
        const pick = global.document.createElement("button");
        pick.type = "button";
        pick.className = "datepicker__pick-calendar";
        container.appendChild(pick);
        dateColumn.appendChild(container);
        row.append(dateColumn);
        return container;
    }
}));

jest.mock("src/decidim/datepicker/generate_timepicker", () => ({
    __esModule: true,
    default: (input, row) => {
        const timeColumn = global.document.createElement("div");
        timeColumn.className = "datepicker__time-column";

        const time = global.document.createElement("input");
        time.id = `${input.id}_time`;
        time.type = "text";
        time.setAttribute("data-validator", "hoursMinutes");
        if (input.hasAttribute("required")) {
            time.required = true;
        }
        timeColumn.appendChild(time);

        const frame = global.document.createElement("div");
        frame.className = "datepicker__time-frame";
        ["datepicker__select-clock", "datepicker__reset-clock"].forEach((className) => {
            const button = global.document.createElement("button");
            button.type = "button";
            button.className = className;
            frame.appendChild(button);
        });
        timeColumn.appendChild(frame);
        row.append(timeColumn);
        return frame;
    }
}));

import formDatePicker from "src/decidim/datepicker/form_datepicker";

function installFormValidator(form) {
    const formValidator = {
        inputElements: Array.from(form.querySelectorAll("input, textarea, select")),
        validationOptions: {
            liveValidate: true,
            validateOnBlur: true,
            validateOn: "fieldChange",
            a11yAttributes: false,
            validators: {}
        },
        addAccessibilityAttributes() {},
        validateSingleInput(inputElement) {
            if (inputElement.hasAttribute("data-validator-ignore")) {
                return true;
            }

            const failed = [];
            if (inputElement.hasAttribute("required") && inputElement.value.trim() === "") {
                failed.push("required");
            }

            const validatorName = inputElement.getAttribute("data-validator");
            const validator = validatorName && formValidator.validationOptions.validators[validatorName];
            if (validator && !validator(inputElement)) {
                failed.push(validatorName);
            }

            const errorElements = [...form.querySelectorAll(`[data-form-error-for="${inputElement.id}"]`)];
            const valid = failed.length === 0;
            errorElements.forEach((errorElement) => errorElement.classList.toggle("is-visible", !valid));
            if (valid) {
                inputElement.classList.remove("is-invalid-input");
                inputElement.removeAttribute("aria-invalid");
                inputElement.dispatchEvent(new CustomEvent("valid.formvalidator", {
                    detail: { input: inputElement, failedValidators: failed }
                }));
            }
            return valid;
        }
    };

    global.Stimulus = {
        getControllerForElementAndIdentifier: (element, identifier) => (
            element === form && identifier === "form-validator" ? { formValidator } : null
        )
    };

    return formValidator;
}

function errorFor(inputId) {
    return document.querySelector(`[data-form-error-for="${inputId}"]`);
}

describe("form date and time validation", () => {
    beforeEach(() => {
        document.body.innerHTML = `
            <form id="event-form">
                <label>
                    Data rozpoczęcia wydarzenia
                    <input id="event_event_start_date" type="date" required>
                    <span class="form-error">Data jest wymagana</span>
                </label>
                <label>
                    Rozpoczęcie zapisów
                    <input id="event_registration_start_date" type="datetime-local" required>
                    <span class="form-error">Data i godzina są wymagane</span>
                </label>
            </form>
        `;
        installFormValidator(document.getElementById("event-form"));
        formDatePicker(document.getElementById("event_event_start_date"));
        formDatePicker(document.getElementById("event_registration_start_date"));
    });

    afterEach(() => {
        delete global.Stimulus;
    });

    it("shows the required message after leaving an empty date and clears it for a valid date", () => {
        const dateInput = document.getElementById("event_event_start_date_date");
        const errorElement = errorFor(dateInput.id);

        dateInput.dispatchEvent(new Event("blur"));
        expect(errorElement.classList.contains("is-visible")).toBe(true);

        dateInput.value = "32/01/2026";
        dateInput.dispatchEvent(new Event("blur"));
        expect(errorElement.classList.contains("is-visible")).toBe(true);

        dateInput.value = "15/10/2026";
        dateInput.dispatchEvent(new Event("blur"));
        expect(errorElement.classList.contains("is-visible")).toBe(false);
        expect(document.getElementById("event_event_start_date").hasAttribute("data-validator-ignore")).toBe(true);
    });

    it("clears the date error when a calendar selection changes the visible input", () => {
        const dateInput = document.getElementById("event_event_start_date_date");
        const errorElement = errorFor(dateInput.id);

        dateInput.dispatchEvent(new Event("blur"));
        dateInput.value = "15/10/2026";
        dateInput.closest(".datepicker__date-column").querySelector(".datepicker__pick-calendar").click();

        expect(errorElement.classList.contains("is-visible")).toBe(false);
    });

    it("shows the required message after leaving an empty time and clears it for a valid time", () => {
        const timeInput = document.getElementById("event_registration_start_date_time");
        const errorElement = errorFor(timeInput.id);

        timeInput.dispatchEvent(new Event("blur"));
        expect(errorElement.classList.contains("is-visible")).toBe(true);

        timeInput.value = "25:99";
        timeInput.dispatchEvent(new Event("blur"));
        expect(errorElement.classList.contains("is-visible")).toBe(true);

        timeInput.value = "09:30";
        timeInput.dispatchEvent(new Event("blur"));
        expect(errorElement.classList.contains("is-visible")).toBe(false);
        expect(document.getElementById("event_registration_start_date").hasAttribute("data-validator-ignore")).toBe(true);
    });
});

describe("server validation errors on datetime fields", () => {
    const message = "Data i godzina zakończenia nie mogą być w przyszłości";

    beforeEach(() => {
        document.body.innerHTML = `
            <form id="work-card-form">
                <label>
                    Data zakończenia
                    <div class="field_with_errors">
                        <input id="work_card_end_date" type="datetime-local" required hide_help="true" value="2026-10-20T18:52">
                    </div>
                    <small class="form-error is-visible">${message}</small>
                </label>
            </form>
        `;
        installFormValidator(document.getElementById("work-card-form"));
        formDatePicker(document.getElementById("work_card_end_date"));
    });

    afterEach(() => {
        delete global.Stimulus;
    });

    it("places the server message under both the date and time inputs", () => {
        const dateLabel = document.querySelector(".datepicker__date-column-wrapper > label");
        expect(dateLabel.querySelector(".form-error")).toBeNull();

        const dateInput = document.getElementById("work_card_end_date_date");
        const timeInput = document.getElementById("work_card_end_date_time");
        const dateError = errorFor(dateInput.id);
        const timeError = errorFor(timeInput.id);

        expect(dateError.textContent).toBe(message);
        expect(timeError.textContent).toBe(message);
        expect(dateError.classList.contains("is-visible")).toBe(true);
        expect(timeError.classList.contains("is-visible")).toBe(true);
        expect(dateInput.closest(".datepicker__date-column").nextElementSibling).toBe(dateError);
        expect(timeInput.closest(".datepicker__time-column").nextElementSibling).toBe(timeError);
    });

    it("keeps the server message until the visible date or time changes", () => {
        const dateInput = document.getElementById("work_card_end_date_date");
        const timeInput = document.getElementById("work_card_end_date_time");
        const dateError = errorFor(dateInput.id);
        const timeError = errorFor(timeInput.id);

        dateInput.dispatchEvent(new Event("blur"));
        timeInput.dispatchEvent(new Event("blur"));

        expect(dateError.classList.contains("is-visible")).toBe(true);
        expect(timeError.classList.contains("is-visible")).toBe(true);
        expect(dateInput.classList.contains("is-invalid-input")).toBe(true);
        expect(dateInput.getAttribute("aria-invalid")).toBe("true");
        expect(timeInput.classList.contains("is-invalid-input")).toBe(true);
        expect(timeInput.getAttribute("aria-invalid")).toBe("true");

        dateInput.value = "21/10/2026";
        dateInput.dispatchEvent(new Event("blur"));

        expect(dateError.classList.contains("is-visible")).toBe(false);
        expect(dateInput.classList.contains("is-invalid-input")).toBe(false);
        expect(timeError.classList.contains("is-visible")).toBe(true);

        timeInput.value = "19:00";
        timeInput.dispatchEvent(new Event("blur"));

        expect(timeError.classList.contains("is-visible")).toBe(false);
        expect(timeInput.classList.contains("is-invalid-input")).toBe(false);
    });
});

describe("server validation errors on date fields", () => {
    const message = "Data zakończenia oferty nie może być przeszła";

    beforeEach(() => {
        document.body.innerHTML = `
            <form id="offer-form">
                <label>
                    Oferta widoczna do
                    <input id="offer_visibility_end_date" type="date" required value="2026-01-01">
                    <small class="form-error is-visible">${message}</small>
                </label>
            </form>
        `;
        installFormValidator(document.getElementById("offer-form"));
        formDatePicker(document.getElementById("offer_visibility_end_date"));
    });

    afterEach(() => {
        delete global.Stimulus;
    });

    it("keeps the server message until the visible date changes", () => {
        const dateInput = document.getElementById("offer_visibility_end_date_date");
        const dateError = errorFor(dateInput.id);

        dateInput.dispatchEvent(new Event("blur"));

        expect(dateError.textContent).toBe(message);
        expect(dateError.classList.contains("is-visible")).toBe(true);
        expect(dateInput.classList.contains("is-invalid-input")).toBe(true);
        expect(dateInput.getAttribute("aria-invalid")).toBe("true");

        dateInput.value = "02/11/2026";
        dateInput.dispatchEvent(new Event("blur"));

        expect(dateError.classList.contains("is-visible")).toBe(false);
        expect(dateInput.classList.contains("is-invalid-input")).toBe(false);
        expect(dateInput.hasAttribute("aria-invalid")).toBe(false);
    });
});
