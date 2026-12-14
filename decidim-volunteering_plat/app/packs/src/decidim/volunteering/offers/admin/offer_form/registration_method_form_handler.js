import {createFormFieldChangeConfirmationHandler} from "./form_field_change_confirmation_handler";
import {refreshControlValidation} from "../offer_form_helpers";
import {OfferFormHandler} from "./offer_form_handler";
import {PositionsFormHandler} from "./positions_form_handler";
import {VolunteersManagementModulesFormHandler} from "./volunteers_management_modules_form_handler";
import FormValidator from "src/decidim/controllers/form_validator/form_validator"

export const RegistrationMethodType = Object.freeze({
  DecidimForm: 'decidim_form',
  Email: 'email',
  Url: 'external'
});

export class RegistrationMethodFormHandler extends OfferFormHandler {

  /**
   * @private
   * @type {PositionsFormHandler}
   */
  positionsFormHandler;

  /**
   * @private
   * @type {VolunteersManagementModulesFormHandler}
   */
  volunteersManagementFormHandler;

  /**
   * @private
   * @type {HTMLInputElement[]}
   */
  registrationMethodInputElements;

  /**
   * @private
   * @type {HTMLElement}
   */
  registrationMethodRootElement;

  /**
   * @private
   * @type {string}
   */
  registrationMethodRootElementId = 'registration-method-group';

  /**
   * @private
   * @type {HTMLInputElement}
   */
  registrationEmailInput

  /**
   * @private
   * @type {HTMLInputElement}
   */
  registrationUrlInput

  /**
   * @private
   * @type {FormValidator}
   */
  formValidator

  constructor(options = {}) {
    super();
    this.formValidator = Stimulus.getControllerForElementAndIdentifier(this.form, 'form-validator').formValidator;
    this.options = options;
    this.initializeElements();
    this.bind();
    this.initializeListeners();
    this.createFormFieldChangeConfirmation();
  }

  initialize(positionsFormHandler, volunteersManagementFormHandler) {
    this.positionsFormHandler = positionsFormHandler;
    this.volunteersManagementFormHandler = volunteersManagementFormHandler;
  }

  isDecidimSelected() {
    return this.isSelectedRegistrationMethod(RegistrationMethodType.DecidimForm);
  }

  isSelectedRegistrationMethod(method) {
    return this.registrationMethodInputElements.some(input => input.checked && input.value === method);
  }

  /**
   * @private
   */
  createFormFieldChangeConfirmation() {
    createFormFieldChangeConfirmationHandler({
      rootElementSelector: `#${this.registrationMethodRootElementId}`,
      listenElements: (element) => element instanceof HTMLInputElement && element.type === 'radio',
      showConfirmationCondition: () => this.showConfirmationCondition(),
    });
  }

  /**
   * @private
   */
  bind() {
    this.handleRegistrationMethodChange = this.handleRegistrationMethodChange.bind(this);
  }

  /**
   * @private
   */
  initializeElements() {
    this.registrationMethodRootElement = document.getElementById(this.registrationMethodRootElementId);
    this.registrationMethodInputElements = [...this.registrationMethodRootElement.querySelectorAll('input[type="radio"]')];
    this.registrationEmailInput = this.registrationMethodRootElement.querySelector('input[name="offer[registration_email]"]');
    this.registrationUrlInput = this.registrationMethodRootElement.querySelector('input[name="offer[registration_url]"]');
  }

  /**
   * @private
   */
  initializeListeners() {
    this.registrationMethodRootElement.addEventListener('change', this.handleRegistrationMethodChange);
  }

  /**
   * @private
   * @param event {Event}
   */
  handleRegistrationMethodChange(event) {
    const target = event.target;
    if (!(target instanceof HTMLInputElement) || target.type !== 'radio') return;

    const isEmail = target.value === RegistrationMethodType.Email;
    const isUrl = target.value === RegistrationMethodType.Url;
    const isDecidim = target.value === RegistrationMethodType.DecidimForm;

    this.setEmailRegistrationMethodSelected(isEmail);
    this.setUrlRegistrationMethodSelected(isUrl);

    if (this.options.onChange instanceof Function) {
      this.options.onChange(event.target);
    }
    if (this.options.onInternalRegistrationSelect instanceof Function && isDecidim) {
      this.options.onInternalRegistrationSelect();
    }
    if (this.options.onInternalRegistrationSelect instanceof Function && (isEmail || isUrl)) {
      this.options.onExternalRegistrationSelect();
    }
  }

  /**
   * @private
   * @returns {boolean}
   */
  hasQuestionnaireQuestions() {
    return !!this.form.querySelectorAll('.questionnaire-question:not(.hidden) [name*="questionnaire[questions]"]').length
  }

  /**
   * @private
   */
  showConfirmationCondition() {
    return !this.isDecidimSelected() && (this.hasQuestionnaireQuestions() || this.volunteersManagementFormHandler.hasSelectedOption() || this.positionsFormHandler.hasSelectedOption());
  }

  /**
   *
   * @param selected {boolean}
   */
  setEmailRegistrationMethodSelected(selected) {
    this.registrationEmailInput.parentElement.classList.toggle('hidden', !selected);
    this.registrationEmailInput.required = selected;
    if (!selected) {
      this.registrationEmailInput.value = '';
    }
    refreshControlValidation(this.formValidator, [this.registrationEmailInput], { ignore: !selected });
  }

  /**
   *
   * @param selected {boolean}
   */
  setUrlRegistrationMethodSelected(selected) {
    this.registrationUrlInput.parentElement.classList.toggle('hidden', !selected);
    this.registrationUrlInput.required = selected;
    if (!selected){
      this.registrationUrlInput.value = '';
    }
    refreshControlValidation(this.formValidator, [this.registrationUrlInput], { ignore: !selected });
  }
}

export function createRegistrationMethodFormHandler(options) {
  return new RegistrationMethodFormHandler(options);
}
