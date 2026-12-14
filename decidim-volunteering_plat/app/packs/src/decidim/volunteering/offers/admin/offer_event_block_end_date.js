import { dateToInputFormat } from "src/decidim/utils/date_util";

/**
 * Hours and minutes from an HH:mm value.
 * @param {string|null|undefined} value
 * @returns {{hours: number, minutes: number}|null}
 */
export function readHoursMinutes(value) {
    const match = /^(\d{2}):(\d{2})/.exec(value || "");
    if (!match) {
        return null;
    }

    return { hours: Number(match[1]), minutes: Number(match[2]) };
}

/**
 * Hidden end_at for a one-day event: the event's local calendar day plus the block end time.
 * The time comes from the visible time field, or from an end_at that already has one.
 * Returns null when no time has been chosen yet.
 * @param {Date} eventDate
 * @param {string|null|undefined} timeValue
 * @param {string|null|undefined} hiddenDateTime
 * @returns {string|null}
 */
export function composeOneDayBlockEndAt(eventDate, timeValue, hiddenDateTime) {
    if (!eventDate) {
        return null;
    }

    const hiddenTime = (hiddenDateTime || "").split("T")[1];
    const endTime = readHoursMinutes(timeValue) || readHoursMinutes(hiddenTime);
    if (!endTime) {
        return null;
    }

    const endDate = new Date(
        eventDate.getFullYear(),
        eventDate.getMonth(),
        eventDate.getDate(),
        endTime.hours,
        endTime.minutes
    );

    return dateToInputFormat(endDate);
}
