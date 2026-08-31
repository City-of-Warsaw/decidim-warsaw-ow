import {
  remainingTimeParts,
  initOfferCountdowns,
  destroyOfferCountdowns,
  parseI18n
} from "./offer_remaining_time";

const DAY_MS = 24 * 60 * 60 * 1000;
const HOUR_MS = 60 * 60 * 1000;
const MINUTE_MS = 60 * 1000;

function countdownMarkup({ mode, endsAt, i18n, labelHtml, extraHtml = "" }) {
  return `
    <div data-offer-countdown data-countdown-mode="${mode}" data-ends-at="${endsAt}">
      <script type="application/json" data-countdown-i18n>${JSON.stringify(i18n)}</script>
      ${labelHtml}
      ${extraHtml}
    </div>
  `;
}

describe("remainingTimeParts", () => {
  const now = Date.parse("2026-08-06T12:00:00+02:00");

  it("returns days when at least 24 hours remain (floor)", () => {
    expect(remainingTimeParts(now + DAY_MS, now)).toEqual({ unit: "days", count: 1 });
  });

  it("floors 23h50 to 23 hours, not 24", () => {
    expect(remainingTimeParts(now + (23 * HOUR_MS) + (50 * MINUTE_MS), now)).toEqual({
      unit: "hours",
      count: 23
    });
  });

  it("never returns 0 hours — switches to minutes", () => {
    expect(remainingTimeParts(now + (50 * MINUTE_MS), now)).toEqual({
      unit: "minutes",
      count: 50
    });
  });

  it("returns seconds below 1 minute", () => {
    expect(remainingTimeParts(now + 59000, now)).toEqual({
      unit: "seconds",
      count: 59
    });
  });

  it("never returns 0 seconds for positive remaining ms under 1s", () => {
    expect(remainingTimeParts(now + 500, now)).toEqual({
      unit: "seconds",
      count: 1
    });
  });

  it("returns expired when time has passed", () => {
    expect(remainingTimeParts(now - 1, now)).toEqual({ unit: "expired", count: 0 });
  });

  it("returns expired at exactly zero", () => {
    expect(remainingTimeParts(now, now)).toEqual({ unit: "expired", count: 0 });
  });
});

describe("parseI18n", () => {
  afterEach(() => {
    document.body.innerHTML = "";
  });

  it("reads translations from JSON script tag", () => {
    const i18n = { expired: "Nabór zakończony", text: { one: "a", other: "b" }, time: {} };
    document.body.innerHTML = countdownMarkup({
      mode: "card",
      endsAt: new Date().toISOString(),
      i18n,
      labelHtml: "<p data-countdown-label></p>"
    });

    expect(parseI18n(document.querySelector("[data-offer-countdown]"))).toEqual(i18n);
  });

  it("returns null for broken JSON and keeps SSR safe", () => {
    document.body.innerHTML = `
      <div data-offer-countdown data-countdown-mode="card" data-ends-at="${new Date().toISOString()}">
        <script type="application/json" data-countdown-i18n>{broken</script>
        <p data-countdown-label><span data-countdown-text>SSR</span></p>
      </div>
    `;

    expect(parseI18n(document.querySelector("[data-offer-countdown]"))).toBeNull();
  });
});

describe("initOfferCountdowns", () => {
  const cardI18n = {
    text: {
      days: { one: "Na zgłoszenie został", few: "Na zgłoszenie zostało", many: "Na zgłoszenie zostało", other: "Na zgłoszenie zostało" },
      hours: { one: "Na zgłoszenie została", few: "Na zgłoszenie zostały", many: "Na zgłoszenie zostało", other: "Na zgłoszenie zostało" },
      minutes: { one: "Na zgłoszenie została", few: "Na zgłoszenie zostały", many: "Na zgłoszenie zostało", other: "Na zgłoszenie zostało" },
      seconds: { one: "Na zgłoszenie została", few: "Na zgłoszenie zostały", many: "Na zgłoszenie zostało", other: "Na zgłoszenie zostało" }
    },
    time: {
      days: { one: " %{count} dzień", few: " %{count} dni", many: " %{count} dni", other: " %{count} dni" },
      hours: { one: " %{count} godzina", few: " %{count} godziny", many: " %{count} godzin", other: " %{count} godzin" },
      minutes: { one: " %{count} minuta", few: " %{count} minuty", many: " %{count} minut", other: " %{count} minut" },
      seconds: { one: " %{count} sekunda", few: " %{count} sekundy", many: " %{count} sekund", other: " %{count} sekund" }
    },
    expired: "Nabór zakończony"
  };

  afterEach(() => {
    destroyOfferCountdowns(document);
    document.body.innerHTML = "";
    jest.useRealTimers();
  });

  it("updates card label and disables CTA when expired", () => {
    jest.useFakeTimers();
    jest.setSystemTime(new Date("2026-08-06T12:00:00+02:00"));

    const endsAt = new Date("2026-08-06T11:59:00+02:00").toISOString();

    document.body.innerHTML = countdownMarkup({
      mode: "card",
      endsAt,
      i18n: cardI18n,
      labelHtml: `
        <p data-countdown-label>
          <span data-countdown-text>Na zgłoszenie zostało</span>
          <span data-countdown-counter> 1 min.</span>
        </p>
      `,
      extraHtml: '<a href="/oferty/1" data-countdown-cta>Sprawdź szczegóły</a>'
    });

    initOfferCountdowns(document);

    const label = document.querySelector("[data-countdown-label]");
    const cta = document.querySelector("[data-countdown-cta]");

    expect(label.textContent.trim()).toBe("Nabór zakończony");
    expect(cta.getAttribute("aria-disabled")).toBe("true");
    expect(cta.getAttribute("tabindex")).toBe("-1");
    expect(cta.classList.contains("pointer-events-none")).toBe(true);
  });

  it("renders floored hours on card while active", () => {
    jest.useFakeTimers();
    jest.setSystemTime(new Date("2026-08-06T12:00:00+02:00"));

    const endsAt = new Date("2026-08-07T11:50:00+02:00").toISOString();

    document.body.innerHTML = countdownMarkup({
      mode: "card",
      endsAt,
      i18n: cardI18n,
      labelHtml: `
        <p data-countdown-label>
          <span data-countdown-text></span>
          <span data-countdown-counter></span>
        </p>
      `,
      extraHtml: '<a href="/oferty/1" data-countdown-cta>Sprawdź szczegóły</a>'
    });

    initOfferCountdowns(document);

    expect(document.querySelector("[data-countdown-text]").textContent).toBe("Na zgłoszenie zostały");
    expect(document.querySelector("[data-countdown-counter]").textContent).toBe(" 23 godziny");
    expect(document.querySelector("[data-countdown-cta]").getAttribute("aria-disabled")).toBeNull();
  });

  it("uses feminine verb for one hour on card", () => {
    jest.useFakeTimers();
    jest.setSystemTime(new Date("2026-08-06T12:00:00+02:00"));

    const endsAt = new Date("2026-08-06T13:00:00+02:00").toISOString();

    document.body.innerHTML = countdownMarkup({
      mode: "card",
      endsAt,
      i18n: cardI18n,
      labelHtml: `
        <p data-countdown-label>
          <span data-countdown-text></span>
          <span data-countdown-counter></span>
        </p>
      `,
      extraHtml: '<a href="/oferty/1" data-countdown-cta>Sprawdź szczegóły</a>'
    });

    initOfferCountdowns(document);

    expect(document.querySelector("[data-countdown-text]").textContent).toBe("Na zgłoszenie została");
    expect(document.querySelector("[data-countdown-counter]").textContent).toBe(" 1 godzina");
  });

  it("counts down seconds", () => {
    jest.useFakeTimers();
    jest.setSystemTime(new Date("2026-08-06T12:00:00+02:00"));

    const endsAt = new Date("2026-08-06T12:00:45+02:00").toISOString();

    document.body.innerHTML = countdownMarkup({
      mode: "card",
      endsAt,
      i18n: cardI18n,
      labelHtml: `
        <p class="offer-card__remaining-time" data-countdown-label role="timer" aria-live="polite" aria-atomic="true">
          <span data-countdown-text></span>
          <span data-countdown-counter></span>
        </p>
      `,
      extraHtml: '<a href="/oferty/1" data-countdown-cta>Sprawdź szczegóły</a>'
    });

    initOfferCountdowns(document);

    expect(document.querySelector("[data-countdown-text]").textContent).toBe("Na zgłoszenie zostało");
    expect(document.querySelector("[data-countdown-counter]").textContent).toBe(" 45 sekund");
  });

  it("manages aria-live for screen readers across unit changes", () => {
    jest.useFakeTimers();
    jest.setSystemTime(new Date("2026-08-06T12:00:00+02:00"));

    document.body.innerHTML = countdownMarkup({
      mode: "card",
      endsAt: new Date("2026-08-06T12:01:30+02:00").toISOString(),
      i18n: cardI18n,
      labelHtml: `
        <p data-countdown-label role="timer" aria-live="polite" aria-atomic="true">
          <span data-countdown-text></span>
          <span data-countdown-counter></span>
        </p>
      `
    });

    const label = document.querySelector("[data-countdown-label]");
    const root = document.querySelector("[data-offer-countdown]");

    initOfferCountdowns(document);
    expect(label.getAttribute("role")).toBe("timer");
    expect(label.getAttribute("aria-atomic")).toBe("true");
    expect(label.getAttribute("aria-live")).toBe("polite");
    expect(document.querySelector("[data-countdown-counter]").textContent).toBe(" 1 minuta");

    root.dataset.endsAt = new Date("2026-08-06T12:00:45+02:00").toISOString();
    initOfferCountdowns(document);
    expect(label.getAttribute("aria-live")).toBe("polite");
    expect(document.querySelector("[data-countdown-counter]").textContent).toBe(" 45 sekund");

    root.dataset.endsAt = new Date("2026-08-06T12:00:30+02:00").toISOString();
    initOfferCountdowns(document);
    expect(label.getAttribute("aria-live")).toBe("off");

    root.dataset.endsAt = new Date("2026-08-06T11:59:00+02:00").toISOString();
    initOfferCountdowns(document);
    expect(label.getAttribute("aria-live")).toBe("assertive");
    expect(label.textContent.trim()).toBe("Nabór zakończony");
  });

  it("preserves SSR label when i18n JSON is missing", () => {
    jest.useFakeTimers();
    jest.setSystemTime(new Date("2026-08-06T12:00:00+02:00"));

    const endsAt = new Date("2026-08-07T11:50:00+02:00").toISOString();

    document.body.innerHTML = `
      <div data-offer-countdown data-countdown-mode="card" data-ends-at="${endsAt}">
        <p data-countdown-label>
          <span data-countdown-text>Na zgłoszenie zostało</span>
          <span data-countdown-counter> 23 godziny</span>
        </p>
      </div>
    `;

    initOfferCountdowns(document);

    expect(document.querySelector("[data-countdown-text]").textContent).toBe("Na zgłoszenie zostało");
    expect(document.querySelector("[data-countdown-counter]").textContent).toBe(" 23 godziny");
  });

  it("updates details label with date and disables join CTAs when expired", () => {
    jest.useFakeTimers();
    jest.setSystemTime(new Date("2026-08-06T12:00:00+02:00"));

    const endsAt = new Date("2026-08-06T11:59:00+02:00").toISOString();
    const detailsI18n = {
      days: { one: "Oferta ważna jeszcze %{count} dzień do %{date}", few: "Oferta ważna jeszcze %{count} dni do %{date}", many: "Oferta ważna jeszcze %{count} dni do %{date}", other: "Oferta ważna jeszcze %{count} dni do %{date}" },
      hours: { one: "Oferta ważna jeszcze %{count} godzinę do %{date}", few: "Oferta ważna jeszcze %{count} godziny do %{date}", many: "Oferta ważna jeszcze %{count} godzin do %{date}", other: "Oferta ważna jeszcze %{count} godzin do %{date}" },
      minutes: { one: "Oferta ważna jeszcze %{count} minutę do %{date}", few: "Oferta ważna jeszcze %{count} minuty do %{date}", many: "Oferta ważna jeszcze %{count} minut do %{date}", other: "Oferta ważna jeszcze %{count} minut do %{date}" },
      seconds: { one: "Oferta ważna jeszcze %{count} sekundę do %{date}", few: "Oferta ważna jeszcze %{count} sekundy do %{date}", many: "Oferta ważna jeszcze %{count} sekund do %{date}", other: "Oferta ważna jeszcze %{count} sekund do %{date}" },
      expired: "Nabór zakończony",
      date: "6 sierpnia 2026"
    };

    document.body.innerHTML = `
      <div class="offer">
        ${countdownMarkup({
          mode: "details",
          endsAt,
          i18n: detailsI18n,
          labelHtml: "<span data-countdown-label>Oferta ważna jeszcze 1 min. do 6 sierpnia 2026</span>"
        })}
        <a href="/register" data-countdown-cta>Zgłoś się</a>
        <button type="button" data-countdown-cta>Zgłoś się</button>
      </div>
    `;

    initOfferCountdowns(document);

    expect(document.querySelector("[data-countdown-label]").textContent).toBe("Nabór zakończony");
    document.querySelectorAll("[data-countdown-cta]").forEach((cta) => {
      expect(cta.getAttribute("aria-disabled")).toBe("true");
    });
  });
});
