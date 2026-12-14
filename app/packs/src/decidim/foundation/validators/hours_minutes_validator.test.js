import { hoursMinutesValidator } from "./hours_minutes_validator";

describe("HoursMinutesValidator", () => {
    const element = document.createElement("input");
    element.dataset.validator = "hoursMinutes";

    beforeEach(() => {
        element.value = "";
    });

    it("should pass validation when value is empty", () => {
        expect(hoursMinutesValidator(element)).toBe(true);
    });

    it("should pass validation when value is valid", () => {
        const values = ["00:00", "23:59"];
        values.forEach((value) => {
            element.value = value;
            expect(hoursMinutesValidator(element)).toBe(true);
        });
    });

    it("should fail validation when value is in not valid format", () => {
        const values = ["0000", "-00:00", "test", "0e:00", "xx:xx"];
        values.forEach((value) => {
            element.value = value;
            expect(hoursMinutesValidator(element)).toBe(false);
        });
    });

    it("should fail validation when time is equal to 24:00", () => {
        element.value = "24:00";
        expect(hoursMinutesValidator(element)).toBe(false);
    });

    it("should fail validation when time is out of 24 hours", () => {
        element.value = "24:01";
        expect(hoursMinutesValidator(element)).toBe(false);
    });
});
