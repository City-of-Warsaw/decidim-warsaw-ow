import { parseIsoDateAsLocal } from "src/decidim/utils/date_util";
import { composeOneDayBlockEndAt } from "./offer_event_block_end_date";

describe("composeOneDayBlockEndAt", () => {
    const eventDate = parseIsoDateAsLocal("2026-12-15");

    it("builds end_at from the event day and the visible time when end_at is empty", () => {
        expect(composeOneDayBlockEndAt(eventDate, "11:30", "")).toBe("2026-12-15T11:30");
    });

    it("keeps the time already stored on end_at and replaces the day", () => {
        expect(composeOneDayBlockEndAt(eventDate, "", "2026-12-16T09:15")).toBe("2026-12-15T09:15");
    });

    it("leaves end_at unset until a time is chosen", () => {
        expect(composeOneDayBlockEndAt(eventDate, "", "")).toBeNull();
    });
});
