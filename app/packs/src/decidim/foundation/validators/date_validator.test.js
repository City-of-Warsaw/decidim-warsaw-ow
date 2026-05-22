import $ from "jquery"; // eslint-disable-line id-length

import {dateValidator} from './date_validator'

describe('DateValidator', () => {

    const $el = $('<input data-validator="date" />');

    beforeEach(() => {
        $el.val('');
    });

    it('should pass if date is empty', () => {
        expect(dateValidator($el)).toBe(true);
    });

    it('should pass if date is in valid format', () => {
        $el.val('01/01/2025');
        expect(dateValidator($el)).toBe(true);
    });

    it('should pass if entered date is 29/04/2025', () => {
        $el.val('29/04/2025');
        expect(dateValidator($el)).toBe(true);
    });

    it('should pass for February 29th if it is a leap year', () => {
        $el.val('29/02/2024');
        expect(dateValidator($el)).toBe(true);
    });

    it('should pass for February 29th if it is not a leap year', () => {
        $el.val('29/02/2025');
        expect(dateValidator($el)).toBe(false);
    });

    it('should fail if date is out of month range', () => {
        $el.val('32/01/2025');
        expect(dateValidator($el)).toBe(false);
    });

    it('should fail if date is in invalid format', () => {
        $el.val('01.01.2025');
        expect(dateValidator($el)).toBe(false);
    });
});
