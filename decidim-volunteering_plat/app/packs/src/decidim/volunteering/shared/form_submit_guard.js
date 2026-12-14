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
    if (this.formElement) {
      this.formElement.addEventListener('submit', this.handleSubmit);
      this.formElement.addEventListener('forminvalid.formvalidator', this.handleFormInvalidEvent);
      this.formElement.addEventListener('formvalid.formvalidator', this.handleFormValidEvent);
    }
  }

  /**
   * Block a second submit after the first one has been accepted.
   * Disabling buttons is deferred until every submit listener has run,
   * so a cancelled submit (for example a confirmation dialog) keeps the buttons usable.
   * @param {SubmitEvent} event
   * @private
   */
  handleSubmit(event) {
    if (this.submitInProgress) {
      event.preventDefault();
      return;
    }
    window.setTimeout(() => {
      if (event.defaultPrevented || !this.formValid) {
        return;
      }
      this.submitInProgress = true;
      this.disable();
    }, 0);
  }

  /**
   * Handle the form invalid event.
   * @private
   */
  handleFormInvalidEvent() {
    this.formValid = false;
    this.submitInProgress = false;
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