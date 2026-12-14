// The gem class is not on the Jest module path; this stand-in reproduces its required checks
// (decidim-core 0.32.2 form_validator.js#checkIfInputRequired and #validateCheckboxGroup).
jest.mock("src/decidim/controllers/form_validator/form_validator", () => {
  class FormValidator {
    constructor(element) {
      this.element = element;
    }

    checkIfInputRequired(inputElement) {
      if (!inputElement.hasAttribute("required")) {
        return true;
      }
      if (inputElement.type === "radio" || inputElement.type === "checkbox") {
        return inputElement.checked;
      }
      return inputElement.value.trim() !== "";
    }

    validateCheckboxGroup(groupName) {
      const group = [...this.element.querySelectorAll(`input[type="checkbox"][name="${groupName}"]`)];
      const required = group.some((input) => input.hasAttribute("required"));
      return !required || group.some((input) => input.checked);
    }
  }
  return { __esModule: true, default: FormValidator };
}, { virtual: true });

import FormValidator from "src/decidim/controllers/form_validator/form_validator";
import "src/decidim/controllers/form_validator/group_required_fix";

describe("group required fix", () => {
  let form = null;
  let validator = null;

  beforeEach(() => {
    document.body.innerHTML = `
      <form id="form">
        <input type="radio" name="kind" id="main" value="false" required>
        <input type="radio" name="kind" id="branch" value="true" required checked>
        <input type="checkbox" name="format[]" id="online" value="online" required>
        <input type="checkbox" name="format[]" id="in_person" value="in_person" required checked>
        <input type="checkbox" name="tos" id="tos" required>
        <input type="text" name="city" id="city" required>
      </form>`;
    form = document.getElementById("form");
    validator = new FormValidator(form);
  });

  it("does not fail the first radio of a required group when another option is selected", () => {
    expect(validator.checkIfInputRequired(document.getElementById("main"))).toBe(true);
  });

  it("does not fail the first checkbox of a required group when another box is checked", () => {
    expect(validator.checkIfInputRequired(document.getElementById("online"))).toBe(true);
  });

  it("still rejects a required checkbox group with nothing checked", () => {
    expect(validator.validateCheckboxGroup("tos")).toBe(false);
  });

  it("keeps the required check for text inputs", () => {
    expect(validator.checkIfInputRequired(document.getElementById("city"))).toBe(false);
  });
});
