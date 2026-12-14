jest.mock("src/decidim/controllers/form_validator/form_validator", () => {
    class FormValidator {
        initializeValidator() {}
    }

    return { __esModule: true, default: FormValidator };
}, { virtual: true });

import { localizedFormControlValidation } from "src/decidim/foundation/form";
import {
    defaultLocaleRequired,
    registerDefaultLocaleRequiredValidator,
    scopeDefaultLocaleRequiredErrors
} from "./default_locale_required_validator";

/**
 * Mirrors Decidim 0.32.1 FormValidator#findFormErrorElements.
 * A failed check selects every [data-form-error-on] in the form.
 * @param {HTMLFormElement} form
 * @param {HTMLElement} inputElement
 * @param {string[]} failedValidatorNames
 * @returns {HTMLElement[]}
 */
function decidimFindFormErrorElements(form, inputElement, failedValidatorNames = []) {
    const errorElements = [...inputElement.parentElement.querySelectorAll(".form-error")];

    if (inputElement.id) {
        errorElements.push(...form.querySelectorAll(`[data-form-error-for="${inputElement.id}"]`));
    }

    if (!failedValidatorNames.length) {
        return errorElements;
    }

    const generalErrorElements = errorElements.filter((errorElement) => !errorElement.hasAttribute("data-form-error-on"));
    const specificErrorElements = failedValidatorNames.flatMap((validatorName) => {
        return [...form.querySelectorAll(`[data-form-error-on="${validatorName}"]`)];
    });

    return [...generalErrorElements, ...specificErrorElements];
}

function translatedField({ name, locale, value = "" }) {
    const panel = document.createElement("div");
    panel.className = "tabs-panel";
    if (locale !== "pl") {
        panel.classList.add("is-active");
    }

    const input = document.createElement("textarea");
    input.id = `offer_${name}_${locale}`;
    input.value = value;
    input.setAttribute("data-validator", "default_locale_required");

    const error = document.createElement("span");
    error.className = "form-error";
    error.setAttribute("data-form-error-on", "default_locale_required");
    error.textContent = `${name} ${locale}`;

    panel.append(input, error);
    return panel;
}

function buildForm() {
    const form = document.createElement("form");

    ["title", "description"].forEach((name) => {
        const tabs = document.createElement("div");
        tabs.className = "tabs-content";
        tabs.append(
            translatedField({ name, locale: "pl" }),
            translatedField({ name, locale: "en", value: name === "title" ? "qweqweqwe" : "" })
        );
        form.append(tabs);
    });

    const groupError = document.createElement("span");
    groupError.className = "form-error";
    groupError.setAttribute("data-form-error-on", "required");
    groupError.textContent = "Organization type";
    form.append(groupError);

    document.body.append(form);
    return form;
}

function createScopedValidator(form) {
    const formValidator = {
        element: form,
        validationOptions: {
            validators: { default_locale_required: defaultLocaleRequired },
            formErrorClass: "is-visible",
            inputErrorClass: "is-invalid-input"
        },
        findFormErrorElements(inputElement, failedValidatorNames = []) {
            return decidimFindFormErrorElements(form, inputElement, failedValidatorNames);
        },
        addInputErrorClasses(inputElement, failedValidatorNames) {
            this.findFormErrorElements(inputElement, failedValidatorNames).forEach((errorElement) => {
                errorElement.classList.add(this.validationOptions.formErrorClass);
            });
            inputElement.classList.add(this.validationOptions.inputErrorClass);
        },
        removeInputErrorClasses(inputElement) {
            this.findFormErrorElements(inputElement).forEach((errorElement) => {
                errorElement.classList.remove(this.validationOptions.formErrorClass);
            });
            inputElement.classList.remove(this.validationOptions.inputErrorClass);
        },
        validateSingleInput(inputElement) {
            const failedValidatorNames = [];
            const validatorAttribute = inputElement.getAttribute("data-validator") || "";
            validatorAttribute.split(" ").filter(Boolean).forEach((validatorName) => {
                const validator = this.validationOptions.validators[validatorName];
                if (validator && !validator(inputElement)) {
                    failedValidatorNames.push(validatorName);
                }
            });

            if (failedValidatorNames.length === 0) {
                this.removeInputErrorClasses(inputElement);
                return true;
            }

            this.addInputErrorClasses(inputElement, failedValidatorNames);
            return false;
        }
    };

    scopeDefaultLocaleRequiredErrors(formValidator);
    return formValidator;
}

describe("defaultLocaleRequired", () => {
    beforeEach(() => {
        document.body.innerHTML = "";
        window.Decidim = { config: { config: { default_locale: "pl" } } };
        buildForm();
    });

    it("fails when another locale has text and the default locale is empty", () => {
        const englishTitle = document.getElementById("offer_title_en");

        expect(defaultLocaleRequired(englishTitle)).toBe(false);
    });

    it("passes when the default locale is filled", () => {
        document.getElementById("offer_title_pl").value = "Tytuł";

        expect(defaultLocaleRequired(document.getElementById("offer_title_en"))).toBe(true);
    });

    it("passes when the current field is empty", () => {
        const englishDescription = document.getElementById("offer_description_en");
        englishDescription.value = "";

        expect(defaultLocaleRequired(englishDescription)).toBe(true);
    });
});

describe("default locale error scope", () => {
    beforeEach(() => {
        document.body.innerHTML = "";
        window.Decidim = { config: { config: { default_locale: "pl" } } };
    });

    it("shows the message only on the panel being validated", () => {
        const form = buildForm();
        const formValidator = createScopedValidator(form);
        const englishTitle = document.getElementById("offer_title_en");

        formValidator.validateSingleInput(englishTitle);

        expect(englishTitle.classList.contains("is-invalid-input")).toBe(true);
        expect(englishTitle.parentElement.querySelector(".form-error").classList.contains("is-visible")).toBe(true);
        expect(document.getElementById("offer_title_pl").parentElement.querySelector(".form-error").classList.contains("is-visible")).toBe(false);
        expect(document.getElementById("offer_description_en").parentElement.querySelector(".form-error").classList.contains("is-visible")).toBe(false);
    });

    it("leaves messages for other validator names on the form", () => {
        const form = buildForm();
        const formValidator = createScopedValidator(form);
        const englishTitle = document.getElementById("offer_title_en");
        const errorElements = formValidator.findFormErrorElements(englishTitle, ["default_locale_required", "required"]);
        const messages = errorElements.map((errorElement) => errorElement.textContent);

        expect(messages).toContain("title en");
        expect(messages).toContain("Organization type");
        expect(messages).not.toContain("title pl");
        expect(messages).not.toContain("description en");
    });
});

describe("registerDefaultLocaleRequiredValidator", () => {
    beforeEach(() => {
        document.body.innerHTML = "";
    });

    it("installs the rule and the error scope when a validator initializes", () => {
        class LocalFormValidator {
            constructor(form) {
                this.element = form;
                this.validationOptions = { validators: {} };
                this.findFormErrorElements = (inputElement, failedValidatorNames = []) => {
                    return decidimFindFormErrorElements(form, inputElement, failedValidatorNames);
                };
                this.initializeValidator();
            }

            initializeValidator() {}
        }

        registerDefaultLocaleRequiredValidator(LocalFormValidator);
        const form = buildForm();
        const formValidator = new LocalFormValidator(form);
        const englishTitle = document.getElementById("offer_title_en");
        const visibleMessages = formValidator.findFormErrorElements(englishTitle, ["default_locale_required"]).map((errorElement) => errorElement.textContent);

        expect(formValidator.validationOptions.validators.default_locale_required).toBe(defaultLocaleRequired);
        expect(visibleMessages).toEqual(["title en"]);
    });
});

describe("localizedFormControlValidation", () => {
    beforeEach(() => {
        document.body.innerHTML = "";
        window.Decidim = { config: { config: { default_locale: "pl" } } };
    });

    function installFormValidator(form) {
        const formValidator = createScopedValidator(form);
        window.Stimulus = {
            getControllerForElementAndIdentifier(element, identifier) {
                if (element === form && identifier === "form-validator") {
                    return { formValidator };
                }
                return null;
            }
        };
        return formValidator;
    }

    it("clears the other locale message after the default locale is filled", () => {
        const form = buildForm();
        const formValidator = installFormValidator(form);
        const englishTitle = document.getElementById("offer_title_en");
        const polishTitle = document.getElementById("offer_title_pl");

        formValidator.validateSingleInput(englishTitle);
        polishTitle.value = "Tytuł";
        localizedFormControlValidation(polishTitle);

        expect(englishTitle.parentElement.querySelector(".form-error").classList.contains("is-visible")).toBe(false);
        expect(englishTitle.classList.contains("is-invalid-input")).toBe(false);
    });

    it("shows the other locale message after the default locale is cleared", () => {
        const form = buildForm();
        installFormValidator(form);
        const englishTitle = document.getElementById("offer_title_en");
        const polishTitle = document.getElementById("offer_title_pl");
        polishTitle.value = "Tytuł";

        localizedFormControlValidation(polishTitle);
        polishTitle.value = "";
        localizedFormControlValidation(polishTitle);

        expect(englishTitle.parentElement.querySelector(".form-error").classList.contains("is-visible")).toBe(true);
        expect(englishTitle.classList.contains("is-invalid-input")).toBe(true);
    });
});
