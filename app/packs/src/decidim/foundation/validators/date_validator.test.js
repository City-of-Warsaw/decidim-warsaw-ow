import { dateValidator } from "./date_validator";

describe("DateValidator", () => {
    const element = document.createElement("input");
    element.dataset.validator = "date";

    beforeEach(() => {
        element.value = "";
    });

    it("should pass if date is empty", () => {
        expect(dateValidator(element)).toBe(true);
    });

    it("should pass if date is in valid format", () => {
        element.value = "01/01/2025";
        expect(dateValidator(element)).toBe(true);
    });

    it("should pass if entered date is 29/04/2025", () => {
        element.value = "29/04/2025";
        expect(dateValidator(element)).toBe(true);
    });

    it("should pass for February 29th if it is a leap year", () => {
        element.value = "29/02/2024";
        expect(dateValidator(element)).toBe(true);
    });

    it("should pass for February 29th if it is not a leap year", () => {
        element.value = "29/02/2025";
        expect(dateValidator(element)).toBe(false);
    });

    it("should fail if date is out of month range", () => {
        element.value = "32/01/2025";
        expect(dateValidator(element)).toBe(false);
    });

    it("should fail if date is in invalid format", () => {
        element.value = "01.01.2025";
        expect(dateValidator(element)).toBe(false);
    });
});
