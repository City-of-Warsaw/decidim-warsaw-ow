// The gem class is not on the Jest module path; this stand-in reproduces the members used by the
// override (decidim-core 0.32.2 controllers/tooltip/controller.js).
jest.mock("src/decidim/controllers/tooltip/controller", () => {
  class TooltipController {
    constructor(element, tooltip) {
      this.element = element;
      this.tooltip = tooltip;
      this.outsideClickHandler = () => {};
    }

    positionTooltip() {}

    removeAllTooltips() {
      Array.from(globalThis.document.body.children).
        filter((child) => child.id && child.id.startsWith("tooltip")).
        forEach((child) => child.remove());
    }
  }
  return { __esModule: true, default: TooltipController };
}, { virtual: true });

import TooltipController from "src/decidim/controllers/tooltip/controller";
import "src/decidim/controllers/tooltip/tooltip_override";

describe("tooltip override", () => {
  let trigger = null;
  let popup = null;
  let controller = null;

  beforeEach(() => {
    document.body.innerHTML = '<span id="trigger" data-controller="tooltip">Add position</span>';
    trigger = document.getElementById("trigger");
    popup = document.createElement("div");
    popup.id = "tooltip-test";
    popup.setAttribute("aria-hidden", "true");
    controller = new TooltipController(trigger, popup);
  });

  it("does not show the tooltip when the trigger is disabled", () => {
    trigger.setAttribute("data-tooltip-disabled", "true");

    controller.showTooltip();

    expect(popup.isConnected).toBe(false);
    expect(popup.getAttribute("aria-hidden")).toBe("true");
  });

  it("shows the tooltip when the trigger is enabled", () => {
    trigger.setAttribute("data-tooltip-disabled", "false");

    controller.showTooltip();

    expect(popup.parentElement).toBe(document.body);
    expect(popup.getAttribute("aria-hidden")).toBe("false");
    expect(trigger.getAttribute("aria-describedby")).toBe("tooltip-test");
  });

  it("shows the tooltip when the trigger has no disabled attribute", () => {
    controller.showTooltip();

    expect(popup.parentElement).toBe(document.body);
  });

  it("reads the disabled flag from the trigger, not from the popup", () => {
    trigger.setAttribute("data-tooltip-disabled", "true");
    popup.setAttribute("data-tooltip-disabled", "false");

    controller.showTooltip();

    expect(popup.isConnected).toBe(false);
  });

  it("does nothing when the controller has no popup", () => {
    controller.tooltip = null;

    expect(() => controller.showTooltip()).not.toThrow();
  });
});
