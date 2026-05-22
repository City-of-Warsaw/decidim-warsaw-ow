export class FormSubmitGuard {

  /**
   * The form element.
   * @type {HTMLFormElement}
   * @private
   */
  formElement;

  /**
   * Indicates whether the form is valid.
   * @type {boolean}
   * @private
   */
  formValid = false;

  /**
   * Indicates whether the form is currently being submitted.
   * @type {boolean}
   * @private
   */
  submitInProgress = false;

  /**
   * The options for the FormSubmitGuard.
   * @type {Object}
   * @private
   */
  options;

  /**
   * The selector for the form action buttons.
   * @type {string}
   */
  formActionButtonsSelector = 'button';

  constructor(formElement, options = {}) {
    this.formElement = formElement;
    this.options = options;
    this.formActionButtonsSelector = this.options.formActionButtonsSelector || this.formActionButtonsSelector;
    this.bindEvents();
    this.initListeners();
  }

  /**
   * Disable the form submit button.
   */
  disable() {
    this.getFormActionButtons().forEach(button => button.setAttribute('disabled', 'disabled'));
  }

  /**
   * Enable the form submit button.
   */
  enable() {
    this.getFormActionButtons().forEach(button => button.removeAttribute('disabled'));
  }

  /**
   * Bind the event handlers.
   * @private
   */
  bindEvents() {
    this.handleFormInvalidEvent = this.handleFormInvalidEvent.bind(this);
    this.handleFormValidEvent = this.handleFormValidEvent.bind(this);
    this.handleSubmit = this.handleSubmit.bind(this);
  }

  /**
   * Get the form actions root element.
   * @returns {HTMLElement | null}
   * @private
   */
  getFormActionsRootElement() {
    return this.formElement.querySelector(this.options.formActionsRoot);
  }

  /**
   * Get the form action buttons.
   * @returns {HTMLButtonElement[]}
   */
  getFormActionButtons() {
    const formActionsRootElement = this.getFormActionsRootElement();
    if (!formActionsRootElement) {
      return [];
    }
    return [...formActionsRootElement.querySelectorAll(this.formActionButtonsSelector)];
  }

  /**
   * Initialize the event listeners.
   * @private
   */
  initListeners() {
    const formActionsRootElement = this.getFormActionsRootElement();
    if (formActionsRootElement) {
      formActionsRootElement.addEventListener('click', this.handleSubmit);
    }
    this.formElement.addEventListener('submit', this.handleSubmit);
    $(document).on("forminvalid.zf.abide", this.handleFormInvalidEvent);
    $(document).on("formvalid.zf.abide", this.handleFormValidEvent);
  }

  /**
   * Handle the form submit event.
   * @param event {SubmitEvent}
   * @private
   */
  handleSubmit(event) {
    if (!event.target.closest(this.formActionButtonsSelector)) {
      return;
    }
    if (!this.formValid) {
      return;
    }
    event.preventDefault();
    if (this.submitInProgress) {
      return;
    }
    this.submitInProgress = true;
    this.disable();
  }

  /**
   * Handle the form invalid event.
   * @private
   */
  handleFormInvalidEvent() {
    this.formValid = false
  }

  /**
   * Handle the form valid event.
   * @private
   */
  handleFormValidEvent() {
    this.formValid = true;
  }
}

/**
 * Create a new FormSubmit instance.
 * @param formElement {HTMLFormElement}
 * @param options {Object}
 * @returns {FormSubmitGuard}
 */
export function createFormSubmitGuard(formElement, options = {}) {
  return new FormSubmitGuard(formElement, options);
}