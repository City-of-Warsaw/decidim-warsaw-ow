import { eventBlockDateEventRangeValidator } from "./event_block_date_event_range_validator";

function createEventBlockForm({
    eventStart,
    eventEnd,
    blockDate,
    blockTime,
    blockDateTime
}) {
    const form = document.createElement("form");
    form.innerHTML = `
        <input name="offer_event[start_date]" value="${eventStart}" />
        <input name="offer_event[end_date]" value="${eventEnd}" />
        <div class="event-block__date">
            <label>
                <input name="offer_event[blocks_attributes][0][start_at]" value="${blockDateTime}" />
            </label>
            <input id="offer_event_blocks_attributes_0_start_at_date" value="${blockDate}" />
            <input id="offer_event_blocks_attributes_0_start_at_time" value="${blockTime}" />
        </div>
    `;
    document.body.appendChild(form);
    return form;
}

describe("Event block date event range validator", () => {
    afterEach(() => {
        document.body.innerHTML = "";
    });

    it("accepts a block on the local day of a one-day event", () => {
        const form = createEventBlockForm({
            eventStart: "2026-12-15",
            eventEnd: "2026-12-15",
            blockDate: "15/12/2026",
            blockTime: "10:00",
            blockDateTime: "2026-12-15T10:00"
        });

        expect(eventBlockDateEventRangeValidator(form.querySelector("#offer_event_blocks_attributes_0_start_at_date"))).toBe(true);
    });

    it("accepts a block on the second day of a two-day event", () => {
        const form = createEventBlockForm({
            eventStart: "2026-12-15",
            eventEnd: "2026-12-16",
            blockDate: "16/12/2026",
            blockTime: "10:00",
            blockDateTime: "2026-12-16T10:00"
        });

        expect(eventBlockDateEventRangeValidator(form.querySelector("#offer_event_blocks_attributes_0_start_at_date"))).toBe(true);
    });

    it("rejects a block on the day before the event", () => {
        const form = createEventBlockForm({
            eventStart: "2026-12-15",
            eventEnd: "2026-12-15",
            blockDate: "14/12/2026",
            blockTime: "10:00",
            blockDateTime: "2026-12-14T10:00"
        });

        expect(eventBlockDateEventRangeValidator(form.querySelector("#offer_event_blocks_attributes_0_start_at_date"))).toBe(false);
    });

    it("rejects a block after the event end", () => {
        const form = createEventBlockForm({
            eventStart: "2026-12-15",
            eventEnd: "2026-12-16",
            blockDate: "17/12/2026",
            blockTime: "10:00",
            blockDateTime: "2026-12-17T10:00"
        });

        expect(eventBlockDateEventRangeValidator(form.querySelector("#offer_event_blocks_attributes_0_start_at_date"))).toBe(false);
    });
});
