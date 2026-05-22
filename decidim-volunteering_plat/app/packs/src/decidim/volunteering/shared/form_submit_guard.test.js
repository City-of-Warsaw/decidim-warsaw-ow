import { createFormSubmitGuard, FormSubmitGuard } from "./form_submit_guard";

function createGuard({ formElement, formActionsRootSelector, formActionButtonsSelector } = {}) {
  return new FormSubmitGuard(formElement, {
    formActionsRoot: formActionsRootSelector,
    ...(formActionButtonsSelector ? { formActionButtonsSelector } : {})
  });
}

function createFormWithActions({ actionsRootSelector = ".form-actions" } = {}) {
  const form = document.createElement("form");

  const actionsRoot = document.createElement("div");
  actionsRoot.className = actionsRootSelector.replace(".", "");

  const submitBtn = document.createElement("button");
  submitBtn.type = "submit";

  const innerClickTarget = document.createElement("span");
  innerClickTarget.textContent = "submit";
  submitBtn.appendChild(innerClickTarget);

  actionsRoot.appendChild(submitBtn);
  const otherBtn = document.createElement("button");
  otherBtn.type = "button";

  const otherClickTarget = document.createElement("span");
  otherClickTarget.textContent = "other";
  otherBtn.appendChild(otherClickTarget);

  actionsRoot.appendChild(otherBtn);
  form.appendChild(actionsRoot);

  return { form, actionsRoot, submitBtn, innerClickTarget, otherBtn, otherClickTarget };
}

describe("FormSubmitGuard", () => {
  describe("getFormActionButtons/disable/enable", () => {
    it("returns empty array when formActionsRoot does not exist", () => {
      const form = document.createElement("form");
      const guard = createGuard({ formElement: form, formActionsRootSelector: ".form-actions" });

      expect(guard.getFormActionButtons()).toEqual([]);
    });

    it("disables and enables matching submit buttons", () => {
      const { form, submitBtn, otherBtn } = createFormWithActions();
      const guard = createGuard({
        formElement: form,
        formActionsRootSelector: ".form-actions",
        formActionButtonsSelector: 'button[type="submit"]'
      });

      guard.disable();
      expect(submitBtn.getAttribute("disabled")).toBe("disabled");
      expect(otherBtn.hasAttribute("disabled")).toBe(false);

      guard.enable();
      expect(submitBtn.hasAttribute("disabled")).toBe(false);
      expect(otherBtn.hasAttribute("disabled")).toBe(false);
    });
  });

  describe("handleSubmit", () => {
    const submitButtonsSelector = 'button[type="submit"]';

    it("ignores submit when click target is outside submit buttons", () => {
      const { form } = createFormWithActions();
      const guard = createGuard({
        formElement: form,
        formActionsRootSelector: ".form-actions",
        formActionButtonsSelector: submitButtonsSelector
      });

      const outsideTarget = document.createElement("div");
      const preventDefault = jest.fn();

      guard.handleSubmit({ target: outsideTarget, preventDefault });

      expect(preventDefault).not.toHaveBeenCalled();
      expect(guard.submitInProgress).toBe(false);
    });

    it("does nothing when formValid is false", () => {
      const { form, submitBtn, innerClickTarget } = createFormWithActions();
      const guard = createGuard({
        formElement: form,
        formActionsRootSelector: ".form-actions",
        formActionButtonsSelector: submitButtonsSelector
      });

      const preventDefault = jest.fn();
      guard.handleSubmit({ target: innerClickTarget, preventDefault });

      expect(preventDefault).not.toHaveBeenCalled();
      expect(guard.submitInProgress).toBe(false);
      expect(submitBtn.hasAttribute("disabled")).toBe(false);
    });

    it("prevents default, sets submitInProgress and disables buttons when formValid is true", () => {
      const { form, submitBtn, innerClickTarget } = createFormWithActions();
      const guard = createGuard({
        formElement: form,
        formActionsRootSelector: ".form-actions",
        formActionButtonsSelector: submitButtonsSelector
      });

      guard.handleFormValidEvent();

      const preventDefault = jest.fn();
      guard.handleSubmit({ target: innerClickTarget, preventDefault });

      expect(preventDefault).toHaveBeenCalledTimes(1);
      expect(guard.submitInProgress).toBe(true);
      expect(submitBtn.getAttribute("disabled")).toBe("disabled");
    });

    it("when submitInProgress is true: prevents default but does not disable buttons again", () => {
      const { form, submitBtn, innerClickTarget } = createFormWithActions();
      const guard = createGuard({
        formElement: form,
        formActionsRootSelector: ".form-actions",
        formActionButtonsSelector: submitButtonsSelector
      });

      guard.handleFormValidEvent();
      guard.submitInProgress = true;

      const preventDefault = jest.fn();
      submitBtn.removeAttribute("disabled");

      guard.handleSubmit({ target: innerClickTarget, preventDefault });

      expect(preventDefault).toHaveBeenCalledTimes(1);
      expect(guard.submitInProgress).toBe(true);
      expect(submitBtn.hasAttribute("disabled")).toBe(false);
    });

    it("ignores clicks inside a non-matching button even when formValid is true", () => {
      const { form, otherBtn, otherClickTarget } = createFormWithActions();
      const guard = createGuard({
        formElement: form,
        formActionsRootSelector: ".form-actions",
        formActionButtonsSelector: submitButtonsSelector
      });

      guard.handleFormValidEvent();

      const preventDefault = jest.fn();
      guard.handleSubmit({ target: otherClickTarget, preventDefault });

      expect(preventDefault).not.toHaveBeenCalled();
      expect(guard.submitInProgress).toBe(false);
      expect(otherBtn.hasAttribute("disabled")).toBe(false);
    });
  });

  describe("createFormSubmitGuard", () => {
    it("creates a FormSubmitGuard instance", () => {
      const { form } = createFormWithActions();
      const guard = createFormSubmitGuard(form, { formActionsRoot: ".form-actions" });

      expect(guard).toBeInstanceOf(FormSubmitGuard);
      expect(guard.formElement).toBe(form);
      expect(guard.options).toEqual({ formActionsRoot: ".form-actions" });
    });
  });
});

