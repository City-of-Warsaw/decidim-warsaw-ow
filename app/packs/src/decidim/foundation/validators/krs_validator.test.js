import $ from "jquery"; // eslint-disable-line id-length

import {krsValidator} from './krs_validator'

describe('KRS validator', () => {
    const $el = $('<input data-validator="krs" />');

    beforeEach(() => {
        $el.val('');
    });

    it('should pass validation when KRS is empty', () => {
        expect(krsValidator($el)).toBe(true);
    });

    it('should pass validation when KRS has 10 digits', () => {
        $el.val('1234567890');
        expect(krsValidator($el)).toBe(true);
    });

    it('should fail validation when KRS has less than 10 digits', () => {
        $el.val('123456789');
        expect(krsValidator($el)).toBe(false);
    });

    it('should fail validation when KRS has more than 10 digits', () => {
        $el.val('12345678901');
        expect(krsValidator($el)).toBe(false);
    });

    it('should fail validation when KRS contains non-digit characters', () => {
        $el.val('a234567890');
        expect(krsValidator($el)).toBe(false);
    });
})
