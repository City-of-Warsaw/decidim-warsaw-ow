import FormValidator from "src/decidim/controllers/form_validator/form_validator";
import { registerAbideValidator } from "src/decidim/foundation/validators/register_abide_validator";

// WUM-2852: custom validators run only in the forms marked with data-custom-validators.
describe("registerAbideValidator", () => {
  const phone = () => true;

  const validatorsOf = (formHtml) => {
    document.body.innerHTML = formHtml;
    const formValidator = new FormValidator();
    formValidator.element = document.querySelector("form");
    formValidator.validationOptions = { validators: {} };
    formValidator.initializeValidator();
    return formValidator.validationOptions.validators;
  };

  beforeAll(() => registerAbideValidator("phone", phone));

  it("adds the registered validators to a marked form", () => {
    expect(validatorsOf('<form data-custom-validators="true"></form>').phone).toBe(phone);
  });

  it("leaves other forms unchanged", () => {
    expect(validatorsOf("<form></form>")).toEqual({});
  });
});
