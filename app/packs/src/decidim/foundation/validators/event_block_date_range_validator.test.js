import {eventBlockDateRangeValidator} from "./event_block_date_range_validator";
import {createEventBlock} from "./testing/offer_event_helpers";

describe('Event block date range validator', () => {
    it('should pass when all fields are empty', () => {
        const $block = createEventBlock()
        expect(eventBlockDateRangeValidator($block[0])).toBe(true);
    });

    it('should pass when some field is empty', () => {
        const $block = createEventBlock({
            eventBlockStartAtDate: '01/01/2025'
        })
        expect(eventBlockDateRangeValidator($block[0])).toBe(true);
    });

    it('should pass when event block start date and block end date have invalid format', () => {
        const $block = createEventBlock({
            eventBlockStartAtDate: 'invalid-start-date',
            eventBlockEndAtDate: 'invalid-end-date'
        })
        expect(eventBlockDateRangeValidator($block[0])).toBe(true);
    })

    it('should pass when event block start date and event end date are set without time', () => {
        const $block = createEventBlock({
            eventBlockStartAtDate: '18/10/2025',
            eventBlockEndAtDate: '18/10/2025'
        })
        expect(eventBlockDateRangeValidator($block[0])).toBe(true);
    })

    it('should pass when block start date is before block end date', () => {
        const $block = createEventBlock({
            eventBlockStartAtDate: '01/01/2025',
            eventBlockStartAtTime: '00:00',
            eventBlockEndAtDate: '01/01/2025',
            eventBlockEndAtTime: '00:01',
        })
        expect(eventBlockDateRangeValidator($block[0])).toBe(true);
    });

    it('should pass when all fields are present and some of them is incorrect', () => {
        const $block = createEventBlock({
            eventBlockStartAtDate: '01/01/2025',
            eventBlockStartAtTime: '00:00',
            eventBlockEndAtDate: '01/01/2025',
            eventBlockEndAtTime: 'invalid-value',
        })
        expect(eventBlockDateRangeValidator($block[0])).toBe(true);
    });

    it('should fail when block start date is equal to block end date', () => {
        const $block = createEventBlock({
            eventBlockStartAtDate: '01/01/2025',
            eventBlockStartAtTime: '00:00',
            eventBlockEndAtDate: '01/01/2025',
            eventBlockEndAtTime: '00:00',
        })
        expect(eventBlockDateRangeValidator($block[0])).toBe(false);
    });

    it('should fail when block start date is greater than block end date', () => {
        const $block = createEventBlock({
            eventBlockStartAtDate: '01/01/2025',
            eventBlockStartAtTime: '00:01',
            eventBlockEndAtDate: '01/01/2025',
            eventBlockEndAtTime: '00:00',
        })
        expect(eventBlockDateRangeValidator($block[0])).toBe(false);
    });
});

