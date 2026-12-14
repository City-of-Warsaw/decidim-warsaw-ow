import { isCheckboxGroupSatisfied } from "./offer_form_helpers";
import { registerOfferFormValidators } from "./offer_form_validators";

/**
 * Mirrors the checkbox branch of Decidim FormValidator#validateSingleInput.
 * An unchecked required checkbox fails on its own and keeps aria-invalid,
 * even when another checkbox with the same name is already checked.
 * @param {HTMLFormElement} form
 * @returns {object}
 */
function createFormValidator(form) {
  const formValidator = {
    element: form,
    validationOptions: {
      validators: {},
      inputErrorClass: "is-invalid-input",
      formErrorClass: "is-visible"
    },
    validateRadioGroup() {
      return true;
    },
    removeRadioGroupErrorClasses() {},
    removeCheckboxGroupErrorClasses(groupName) {
      form.querySelectorAll(`input[type="checkbox"][name="${groupName}"]`).forEach((checkbox) => {
        checkbox.classList.remove(this.validationOptions.inputErrorClass);
        checkbox.removeAttribute("aria-invalid");
        checkbox.removeAttribute("data-invalid");
      });
    },
    validateSingleInput(inputElement) {
      const group = [...form.querySelectorAll(`input[type="checkbox"][name="${inputElement.name}"]`)];
      const groupRequired = group.some((input) => input.required);
      let minimumRequired = 1;
      group.forEach((input) => {
        const minimumRequiredAttribute = input.getAttribute("data-min-required");
        if (minimumRequiredAttribute) {
          minimumRequired = parseInt(minimumRequiredAttribute, 10);
        }
      });
      const checkedCount = group.filter((input) => input.checked).length;
      const groupValid = !groupRequired || checkedCount >= minimumRequired;
      const individuallyValid = inputElement.type !== "checkbox" || !inputElement.required || inputElement.checked;
      const validatorAttribute = inputElement.getAttribute("data-validator");
      let customValid = true;
      if (validatorAttribute) {
        validatorAttribute.split(" ").forEach((validatorName) => {
          const validator = this.validationOptions.validators[validatorName];
          if (validator && !validator(inputElement, inputElement.required, inputElement.parentElement)) {
            customValid = false;
          }
        });
      }

      const valid = individuallyValid && groupValid && customValid;
      if (valid) {
        inputElement.removeAttribute("aria-invalid");
      } else {
        inputElement.setAttribute("aria-invalid", "true");
        inputElement.classList.add(this.validationOptions.inputErrorClass);
      }
      if (!groupValid) {
        group.forEach((checkbox) => checkbox.setAttribute("aria-invalid", "true"));
      }

      return valid;
    }
  };

  return formValidator;
}

function createCheckboxGroup({ checkedIndexes = [], minimumOnLast = null, required = true } = {}) {
  const form = document.createElement("form");
  const group = document.createElement("div");
  group.className = "form-group";
  const error = document.createElement("div");
  error.className = "form-error";
  error.setAttribute("data-group-error-on", "required");
  group.appendChild(error);

  const checkboxes = [0, 1, 2].map((index) => {
    const input = document.createElement("input");
    input.type = "checkbox";
    input.name = "offer[categories][]";
    input.value = String(index + 1);
    input.required = required;
    if (minimumOnLast && index === 2) {
      input.setAttribute("data-min-required", String(minimumOnLast));
    }
    input.checked = checkedIndexes.includes(index);
    group.appendChild(input);
    return input;
  });

  form.appendChild(group);
  document.body.appendChild(form);
  return { form, checkboxes, error };
}

describe("isCheckboxGroupSatisfied", () => {
  afterEach(() => {
    document.body.innerHTML = "";
  });

  it("is satisfied when another checkbox in the required group stays checked", () => {
    const { form, checkboxes } = createCheckboxGroup({ checkedIndexes: [1, 2] });

    expect(isCheckboxGroupSatisfied(form, checkboxes[0])).toBe(true);
  });

  it("is not satisfied when every required checkbox is unchecked", () => {
    const { form, checkboxes } = createCheckboxGroup();

    expect(isCheckboxGroupSatisfied(form, checkboxes[0])).toBe(false);
  });

  it("does not treat an optional checkbox group as satisfied", () => {
    const { form, checkboxes } = createCheckboxGroup({ checkedIndexes: [0], required: false });

    expect(isCheckboxGroupSatisfied(form, checkboxes[0])).toBe(false);
  });

  it("uses the last data-min-required value in the group", () => {
    const { form, checkboxes } = createCheckboxGroup({ checkedIndexes: [0], minimumOnLast: 2 });

    expect(isCheckboxGroupSatisfied(form, checkboxes[1])).toBe(false);

    checkboxes[1].checked = true;

    expect(isCheckboxGroupSatisfied(form, checkboxes[2])).toBe(true);
  });
});

describe("registerOfferFormValidators checkbox groups", () => {
  afterEach(() => {
    document.body.innerHTML = "";
  });

  it("accepts an unchecked required checkbox when other options in the group are selected", () => {
    const { form, checkboxes } = createCheckboxGroup({ checkedIndexes: [1, 2] });
    const formValidator = createFormValidator(form);
    registerOfferFormValidators(formValidator);

    expect(formValidator.validateSingleInput(checkboxes[0])).toBe(true);
    checkboxes.forEach((checkbox) => {
      expect(checkbox.getAttribute("aria-invalid")).not.toBe("true");
      expect(checkbox.classList.contains("is-invalid-input")).toBe(false);
    });
  });

  it("keeps the group invalid when no checkbox is selected", () => {
    const { form, checkboxes } = createCheckboxGroup();
    const formValidator = createFormValidator(form);
    registerOfferFormValidators(formValidator);

    expect(formValidator.validateSingleInput(checkboxes[0])).toBe(false);
    checkboxes.forEach((checkbox) => {
      expect(checkbox.getAttribute("aria-invalid")).toBe("true");
    });
  });

  it("does not accept the group when a custom validator fails", () => {
    const { form, checkboxes } = createCheckboxGroup({ checkedIndexes: [1] });
    checkboxes[0].setAttribute("data-validator", "alwaysInvalid");
    const formValidator = createFormValidator(form);
    formValidator.validationOptions.validators.alwaysInvalid = () => false;
    registerOfferFormValidators(formValidator);

    expect(formValidator.validateSingleInput(checkboxes[0])).toBe(false);
    expect(checkboxes[0].getAttribute("aria-invalid")).toBe("true");
  });
});
