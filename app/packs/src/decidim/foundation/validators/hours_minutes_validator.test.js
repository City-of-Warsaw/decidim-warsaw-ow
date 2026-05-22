import {hoursMinutesValidator} from "./hours_minutes_validator";

describe('HoursMinutesValidator', () => {
    const $el = $('<input data-validator="hoursMinutes" />');

    beforeEach(() => {
        $el.val('');
    });

    it('should pass validation when value is empty', () => {
        expect(hoursMinutesValidator($el)).toBe(true);
    });

    it('should pass validation when value is valid', () => {
        const values = ['00:00', '23:59'];
        values.forEach(value => {
            $el.val(value);
            expect(hoursMinutesValidator($el)).toBe(true);
        });
    });

    it('should fail validation when value is in not valid format', () => {
        const values = ['0000', '-00:00', 'test', '0e:00', 'xx:xx'];
        values.forEach(value => {
            $el.val(value);
            expect(hoursMinutesValidator($el)).toBe(false);
        });
    });

    it('should fail validation when time is equal to 24:00', () => {
        $el.val('24:00');
        expect(hoursMinutesValidator($el)).toBe(false);
    });

    it('should fail validation when time is out of 24 hours', () => {
        $el.val('24:01');
        expect(hoursMinutesValidator($el)).toBe(false);
    });
});