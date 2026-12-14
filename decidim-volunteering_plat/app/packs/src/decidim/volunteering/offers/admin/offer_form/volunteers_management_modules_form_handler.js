import {OfferFormHandler} from "./offer_form_handler";
import {RecipientsTypeFormHandler} from "./recipients_type_form_handler";
import {RegistrationMethodFormHandler} from "./registration_method_form_handler";
import {refreshControlValidation} from "../offer_form_helpers";

export class VolunteersManagementModulesFormHandler extends OfferFormHandler {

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
   * @type {HTMLInputElement[]}
   */
  managementEnabledRadioInputs;

  /**
   * @private
   * @type {HTMLInputElement[]}
   */
  modulesCheckboxInputs;

  /**
   * @private
   * @type {HTMLElement}
   */
  modulesRootElement;

  /**
   * @private
   * @type {HTMLElement}
   */
  rootElement;

  constructor(options = {}) {
    super();
    this.options = options;
    this.initializeElements();
    this.bind();
    this.initializeListeners();
  }

  hasSelectedOption() {
    return this.managementEnabledRadioInputs.some(input => input.checked);
  }

  initialize(recipientsTypeFormHandler, registrationMethodFormHandler) {
    this.recipientsTypeFormHandler = recipientsTypeFormHandler;
    this.registrationMethodFormHandler = registrationMethodFormHandler;

    const isVisible = this.recipientsTypeFormHandler.isIndividualRecipientTypeSelected() && this.registrationMethodFormHandler.isDecidimSelected()
    if (!this.options.newForm && !isVisible) {
      this.setManagementVisible(isVisible);
    }
  }

  isManagementEnabled() {
    return this.managementEnabledRadioInputs.some(input => input.checked && input.value === 'yes_key');
  }

  /**
   *
   * @param visible {boolean}
   */
  setManagementVisible(visible) {
    this.rootElement.classList.toggle('hidden', !visible);
    this.managementEnabledRadioInputs.forEach(input => {
      input.required = visible;
      input.checked = !visible && input.value === 'no_key';
    })
    refreshControlValidation(this.getFormValidator(), this.managementEnabledRadioInputs, { ignore: !visible });
    this.setModulesVisible(false);
  }

  /**
   *
   * @param visible {boolean}
   */
  setModulesVisible(visible) {
    this.modulesRootElement.classList.toggle('hidden', !visible);
    this.modulesCheckboxInputs.forEach(input => {
      input.required = visible;
      input.checked = false;
    })
    refreshControlValidation(this.getFormValidator(), this.modulesCheckboxInputs, { ignore: !visible });
  }

  /**
   * @private
   */
  bind() {
    this.handleManagementEnabledInputChange = this.handleManagementEnabledInputChange.bind(this);
  }

  /**
   * @private
   */
  initializeElements() {
    this.rootElement = document.getElementById('volunteers_management');
    this.modulesRootElement = document.getElementById('modules_wrapper');
    this.managementEnabledRadioInputs = [...this.rootElement.querySelectorAll('input[type="radio"][name="offer[modules_radio]"]')];
    this.modulesCheckboxInputs = [...this.modulesRootElement.querySelectorAll('input[type="checkbox"][name*="offer[modules][]"]')];
  }

  /**
   * @private
   */
  initializeListeners() {
    this.rootElement.addEventListener('change', this.handleManagementEnabledInputChange);
  }

  handleManagementEnabledInputChange(event) {
    const target = event.target;
    if (!(target instanceof HTMLInputElement) || target.type !== 'radio' || this.managementEnabledRadioInputs.indexOf(target) === -1) {
      return;
    }
    this.setModulesVisible(target.checked && target.value === 'yes_key');
  }
}

export function createVolunteersManagementModulesFormHandler(options = {}) {
  return new VolunteersManagementModulesFormHandler(options);
}