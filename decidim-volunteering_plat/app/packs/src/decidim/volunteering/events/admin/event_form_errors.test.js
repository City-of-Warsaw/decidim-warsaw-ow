const fs = require("fs");
const path = require("path");

const PARTIALS = [
  "decidim-volunteering_plat/app/views/decidim/volunteering/events/admin/events/partials/_recipients.html.erb",
  "decidim-volunteering_plat/app/views/decidim/volunteering/events/admin/events/partials/_registration_method.html.erb",
  "decidim-volunteering_plat/app/views/decidim/volunteering/events/admin/events/partials/_event_location.html.erb"
];

const GROUP_ERROR_IDS = [
  "event_recipients_vplat_volunteer",
  "event_registration_method_decidim_form",
  "event_format_type_online",
  "event_districts_all",
  "event_age_0"
];

/**
 * Mirrors Decidim 0.32.2 FormValidator#findFormErrorElements.
 * A failed "required" check selects every [data-form-error-on="required"] in the form.
 * @param {HTMLFormElement} form
 * @param {HTMLElement} inputElement
 * @param {string[]} failedValidatorNames
 * @returns {HTMLElement[]}
 */
function findFormErrorElements(form, inputElement, failedValidatorNames = []) {
  const errorElements = [];
  const inputIdentifier = inputElement.id;

  errorElements.push(...inputElement.parentElement.querySelectorAll(".form-error"));

  if (inputIdentifier) {
    errorElements.push(...form.querySelectorAll(`[data-form-error-for="${inputIdentifier}"]`));
  }

  if (failedValidatorNames.length > 0) {
    const generalErrorElements = errorElements.filter((errorElement) => !errorElement.hasAttribute("data-form-error-on"));
    const specificErrorElements = [];

    failedValidatorNames.forEach((validatorName) => {
      specificErrorElements.push(...form.querySelectorAll(`[data-form-error-on="${validatorName}"]`));
    });

    return [...generalErrorElements, ...specificErrorElements];
  }

  return errorElements;
}

function showErrors(form, inputElement, failedValidatorNames) {
  findFormErrorElements(form, inputElement, failedValidatorNames).forEach((errorElement) => {
    errorElement.classList.add("is-visible");
  });
}

function createEventForm() {
  document.body.innerHTML = `
    <form id="event-form">
      <label>
        Tytuł
        <input id="event_title_pl" required>
        <span class="form-error" id="title-error">Tytuł jest wymagany</span>
      </label>
      <div class="form-error" data-form-error-for="event_recipients_vplat_volunteer">Odbiorcy</div>
      <label><input type="radio" id="event_recipients_vplat_volunteer" name="event[recipients]" required></label>
      <label><input type="radio" id="event_recipients_other" name="event[recipients]" required></label>
      <div class="form-error" data-form-error-for="event_registration_method_decidim_form">Metoda zapisu</div>
      <div class="form-error" data-form-error-for="event_format_type_online">Format</div>
      <div class="hidden" data-location-type="districts">
        <div class="form-error" data-form-error-for="event_districts_all">Dzielnice</div>
      </div>
      <div id="minimum-age" class="hidden">
        <div class="form-error" data-form-error-for="event_age_0">Wiek</div>
      </div>
    </form>
  `;

  return document.getElementById("event-form");
}

describe("partner event form validation errors", () => {
  it("keeps group errors bound to a control instead of the required validator name", () => {
    const sources = PARTIALS.map((relativePath) => fs.readFileSync(path.join(process.cwd(), relativePath), "utf8")).join("\n");

    expect(sources).not.toContain('data-form-error-on="required"');
    GROUP_ERROR_IDS.forEach((inputId) => {
      expect(sources).toContain(`data-form-error-for="${inputId}"`);
    });
  });

  it("shows only the title error when the title field fails required validation", () => {
    const form = createEventForm();
    const title = form.querySelector("#event_title_pl");

    showErrors(form, title, ["required"]);

    expect(form.querySelector("#title-error").classList.contains("is-visible")).toBe(true);
    GROUP_ERROR_IDS.forEach((inputId) => {
      const errorElement = form.querySelector(`[data-form-error-for="${inputId}"]`);
      expect(errorElement.classList.contains("is-visible")).toBe(false);
    });
  });

  it("shows a group error only when that group's control fails validation", () => {
    const form = createEventForm();
    const recipients = form.querySelector("#event_recipients_vplat_volunteer");

    showErrors(form, recipients, ["required"]);

    expect(form.querySelector('[data-form-error-for="event_recipients_vplat_volunteer"]').classList.contains("is-visible")).toBe(true);
    expect(form.querySelector("#title-error").classList.contains("is-visible")).toBe(false);
    expect(form.querySelector('[data-form-error-for="event_registration_method_decidim_form"]').classList.contains("is-visible")).toBe(false);
    expect(form.querySelector('[data-form-error-for="event_format_type_online"]').classList.contains("is-visible")).toBe(false);
  });
});
