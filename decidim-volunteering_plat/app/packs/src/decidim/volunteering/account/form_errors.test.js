const fs = require("fs");
const path = require("path");
const { scopeAccountFormErrors } = require("./form_errors");

const VOLUNTEER_FORM = "decidim-volunteering_plat/app/views/decidim/account/_volunteer_form.html.erb";

/**
 * Mirrors Decidim 0.32.2 FormValidator#findFormErrorElements before the account form patch.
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

function createFormValidator(form) {
  const formValidator = {
    element: form,
    validationOptions: {
      formErrorSelector: ".form-error",
      formErrorClass: "is-visible"
    },
    findFormErrorElements(inputElement, failedValidatorNames = []) {
      return decidimFindFormErrorElements(form, inputElement, failedValidatorNames);
    },
    addInputErrorClasses(inputElement, failedValidatorNames) {
      this.findFormErrorElements(inputElement, failedValidatorNames).forEach((errorElement) => {
        errorElement.classList.add(this.validationOptions.formErrorClass);
      });
    },
    removeInputErrorClasses(inputElement) {
      this.findFormErrorElements(inputElement).forEach((errorElement) => {
        errorElement.classList.remove(this.validationOptions.formErrorClass);
      });
    }
  };

  scopeAccountFormErrors(formValidator);
  return formValidator;
}

function failedValidators(inputElement) {
  const failed = [];

  if (inputElement.type === "checkbox") {
    if (inputElement.required && !inputElement.checked) {
      failed.push("required");
    }
    return failed;
  }

  if (inputElement.required && inputElement.value.trim() === "") {
    failed.push("required");
  }

  if (inputElement.value && inputElement.getAttribute("pattern") === "email" && !inputElement.value.includes("@")) {
    failed.push("pattern");
  }

  return failed;
}

function validateEntireForm(formValidator) {
  formValidator.element.querySelectorAll("input").forEach((inputElement) => {
    if (inputElement.hasAttribute("data-validator-ignore")) {
      return;
    }

    const failed = failedValidators(inputElement);
    if (failed.length) {
      formValidator.addInputErrorClasses(inputElement, failed);
    } else {
      formValidator.removeInputErrorClasses(inputElement);
    }
  });
}

function accountFormMarkup() {
  return `
    <form class="account-form">
      <div>
        <label>
          Email
          <input id="user_email" type="email" required pattern="email" value="user@example.com">
          <span class="form-error">W tym polu jest błąd</span>
        </label>
        <span class="form-error" data-form-error-for="user_email" data-form-error-on="required">To pole jest wymagane</span>
        <span class="form-error" data-form-error-for="user_email" data-form-error-on="pattern">Nieprawidłowy adres e-mail</span>
      </div>
      <div>
        <label>
          Imię
          <input id="user_first_name" type="text" required value="Anna">
          <span class="form-error">W tym polu jest błąd</span>
        </label>
        <span class="form-error" data-form-error-for="user_first_name" data-form-error-on="required">To pole jest wymagane</span>
      </div>
      <div>
        <label>
          PESEL
          <input id="user_pesel" type="text" required value="12345678901">
        </label>
        <span class="form-error" data-form-error-for="user_pesel" data-form-error-on="required">To pole jest wymagane</span>
        <span class="form-error" data-form-error-for="user_pesel" data-form-error-on="pattern">Nieprawidłowy PESEL</span>
      </div>
      <div>
        <label>
          Paszport
          <input id="user_passport_number" type="text" required value="AB123456">
        </label>
        <span class="form-error" data-form-error-for="user_passport_number" data-form-error-on="required">To pole jest wymagane</span>
      </div>
      <div>
        <label>
          Zgoda
          <input id="user_rodo_profile_adult" type="checkbox" required>
        </label>
        <span class="form-error" data-form-error-for="user_rodo_profile_adult" data-form-error-on="required">To pole jest wymagane</span>
      </div>
    </form>
  `;
}

describe("account form validation errors", () => {
  it("binds the passport message to the passport number field", () => {
    const source = fs.readFileSync(path.join(process.cwd(), VOLUNTEER_FORM), "utf8");

    expect(source).toContain('data-form-error-for="user_passport_number"');
    expect(source).not.toContain('data-form-error-for="user_passport"');
  });

  it("does not show required messages on filled fields when a later field is empty", () => {
    document.body.innerHTML = accountFormMarkup();
    const form = document.querySelector("form");
    const formValidator = createFormValidator(form);

    validateEntireForm(formValidator);

    expect(form.querySelector('[data-form-error-for="user_email"][data-form-error-on="required"]').classList.contains("is-visible")).toBe(false);
    expect(form.querySelector('[data-form-error-for="user_first_name"]').classList.contains("is-visible")).toBe(false);
    expect(form.querySelector('[data-form-error-for="user_rodo_profile_adult"]').classList.contains("is-visible")).toBe(true);
    expect(form.querySelector("#user_email").parentElement.querySelector(".form-error").classList.contains("is-visible")).toBe(false);
  });

  it("shows the email pattern message only on the email field", () => {
    document.body.innerHTML = accountFormMarkup();
    const form = document.querySelector("form");
    form.querySelector("#user_email").value = "not-an-email";
    form.querySelector("#user_rodo_profile_adult").checked = true;
    const formValidator = createFormValidator(form);

    validateEntireForm(formValidator);

    expect(form.querySelector('[data-form-error-for="user_email"][data-form-error-on="pattern"]').classList.contains("is-visible")).toBe(true);
    expect(form.querySelector('[data-form-error-for="user_email"][data-form-error-on="required"]').classList.contains("is-visible")).toBe(false);
    expect(form.querySelector('[data-form-error-for="user_pesel"][data-form-error-on="pattern"]').classList.contains("is-visible")).toBe(false);
    expect(form.querySelector("#user_email").parentElement.querySelector(".form-error").classList.contains("is-visible")).toBe(true);
  });

  it("shows the required message for an empty passport number", () => {
    document.body.innerHTML = accountFormMarkup();
    const form = document.querySelector("form");
    form.querySelector("#user_passport_number").value = "";
    form.querySelector("#user_rodo_profile_adult").checked = true;
    const formValidator = createFormValidator(form);

    validateEntireForm(formValidator);

    expect(form.querySelector('[data-form-error-for="user_passport_number"]').classList.contains("is-visible")).toBe(true);
    expect(form.querySelector('[data-form-error-for="user_email"][data-form-error-on="required"]').classList.contains("is-visible")).toBe(false);
    expect(form.querySelector('[data-form-error-for="user_first_name"]').classList.contains("is-visible")).toBe(false);
  });
});
