/* eslint id-length: ["error", { "exceptions": ["$"] }] */
const $ = require("jquery");
const Foundation = require("foundation-sites")
window.$ = $;
window.Foundation = Foundation;

// FormValidator ships with decidim-core and is resolved only by webpack. Tests that need its behaviour mock it themselves.
jest.mock("src/decidim/controllers/form_validator/form_validator", () => {
  class FormValidator {
    initializeValidator() {}
  }

  return { __esModule: true, default: FormValidator };
}, { virtual: true });
