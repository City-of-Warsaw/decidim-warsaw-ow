import {OfferFormHandler} from "./offer_form_handler";
import {RecipientsTypeFormHandler} from "./recipients_type_form_handler";
import {RegistrationMethodFormHandler} from "./registration_method_form_handler";
import {refreshControlValidation} from "../offer_form_helpers";

export class PositionsFormHandler extends OfferFormHandler {

  /**
   * @private
   * @type {RecipientsTypeFormHandler}
   */
  recipientsTypeFormHandler;

  /**
   * @private
   * @type {RegistrationMethodFormHandler}
   */
  registrationMethodFormHandler;

  /**
   * @private
   * @type {HTMLElement}
   */
  positionsEnabledRootElement = document.getElementById('positions-enabled');

  /**
   * @private
   * @type {HTMLElement}
   */
  positionsManagingElement = document.getElementById('positions');

  /**
   * @private
   * @type {HTMLInputElement[]}
   */
  positionsEnabledInputs = [...this.positionsEnabledRootElement.querySelectorAll('input[type=radio]')];

  constructor(options = {}) {
    super();
    this.options = options;
    this.bind();
    this.initializeListeners()
  }

  hasSelectedOption() {
    return this.positionsEnabledInputs.some(input => input.checked);
  }

  initialize(recipientsTypeFormHandler, registrationMethodFormHandler) {
    this.recipientsTypeFormHandler = recipientsTypeFormHandler;
    this.registrationMethodFormHandler = registrationMethodFormHandler;

    const isVisible = this.recipientsTypeFormHandler.isIndividualRecipientTypeSelected() && this.registrationMethodFormHandler.isDecidimSelected()
    if (!this.options.newForm && !isVisible) {
      this.setPositionsVisible(isVisible);
    }
  }

  isModuleEnabled() {
    return this.positionsEnabledInputs.some(input => input.checked && input.value === 'true');
  }

  /**
   *
   * @param visible {boolean}
   */
  setPositionsVisible(visible) {
    this.positionsEnabledRootElement.classList.toggle('hidden', !visible);
    this.positionsEnabledInputs.forEach(input => {
      input.required = visible;
      input.checked = !visible && input.value === 'false';
    });
    refreshControlValidation(this.getFormValidator(), this.positionsEnabledInputs, { ignore: !visible });
  }

  /**
   *
   * @param visible {boolean}
   */
  setPositionsManagingVisible(visible) {
    this.positionsManagingElement.classList.toggle('hidden', !visible);
  }

  /**
   *
   * @param required {boolean}
   */
  setPositionsRequired(required) {
    this.positionsEnabledInputs.forEach(input => input.required = required);
  }

  /**
   * @private
   */
  handlePositionsEnabledChange(event) {
    this.setPositionsManagingVisible(this.isModuleEnabled());
    if (this.options.onChange instanceof Function) {
      this.options.onChange(event.target);
    }
  }

  /**
   * @private
   */
  bind() {
    this.handlePositionsEnabledChange = this.handlePositionsEnabledChange.bind(this);
  }

  /**
   * @private
   */
  initializeListeners() {
    this.positionsEnabledRootElement.addEventListener('change', this.handlePositionsEnabledChange)
  }
}

export function createPositionsFormHandler(options) {
  return new PositionsFormHandler(options);
}