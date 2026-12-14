import { krsValidator } from "./krs_validator";

describe("KRS validator", () => {
    const element = document.createElement("input");
    element.dataset.validator = "krs";

    beforeEach(() => {
        element.value = "";
    });

    it("should pass validation when KRS is empty", () => {
        expect(krsValidator(element)).toBe(true);
    });

    it("should pass validation when KRS has 10 digits", () => {
        element.value = "1234567890";
        expect(krsValidator(element)).toBe(true);
    });

    it("should fail validation when KRS has less than 10 digits", () => {
        element.value = "123456789";
        expect(krsValidator(element)).toBe(false);
    });

    it("should fail validation when KRS has more than 10 digits", () => {
        element.value = "12345678901";
        expect(krsValidator(element)).toBe(false);
    });

    it("should fail validation when KRS contains non-digit characters", () => {
        element.value = "a234567890";
        expect(krsValidator(element)).toBe(false);
    });
});
