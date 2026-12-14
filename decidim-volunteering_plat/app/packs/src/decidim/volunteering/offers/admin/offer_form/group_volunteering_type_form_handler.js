import {createFormFieldChangeConfirmationHandler} from "./form_field_change_confirmation_handler";
import {AgeFormHandler} from "./age_form_handler";
import {OfferFormHandler} from "./offer_form_handler";
import FormValidator from "src/decidim/controllers/form_validator/form_validator"
import {refreshControlValidation} from "../offer_form_helpers";

const GroupVolunteeringType = {
  Family: 'family_groups',
  Scholar: 'scholar_groups',
  Employees: 'employees_groups'
}

export class GroupVolunteeringTypeFormHandler extends OfferFormHandler {

  /**
   * @type {AgeFormHandler}
   */
  ageFormHandler;

  /**
   * @type {HTMLInputElement[]}
   */
  groupTypeInputs

  /**
   * @private
   */
  formFieldChangeConfirmationHandler;

  /**
   * @type {HTMLElement}
   */
  rootElement;

  rootElementId = 'group_recipients_options';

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
    this.formFieldChangeConfirmationHandler = this.createFormFieldChangeConfirmation();
  }

  getSelectionCount() {
    return this.groupTypeInputs.filter(input => input.checked).length;
  }

  hasSelectedGroupType() {
    return this.groupTypeInputs.some(input => input.checked);
  }

  initialize(ageFormHandler) {
    this.ageFormHandler = ageFormHandler;
  }

  isEmployeesGroupSelected() {
    return this.isOptionSelected(GroupVolunteeringType.Employees);
  }

  isFamilyGroupSelected() {
    return this.isOptionSelected(GroupVolunteeringType.Family);
  }

  isOptionSelected(value) {
    return this.groupTypeInputs.find(input => input.checked && input.value === value);
  }

  /**
   * @param visible {boolean}
   */
  setSectionVisible(visible) {
    this.rootElement.classList.toggle('hidden', !visible);
    this.groupTypeInputs.forEach(input => {
      input.required = visible;
      input.checked = false;
    });
    refreshControlValidation(this.formValidator, this.groupTypeInputs, { ignore: !visible });
  }

  /**
   * @private
   * @returns {FormFieldChangeConfirmationHandler}
   */
  createFormFieldChangeConfirmation() {
    return createFormFieldChangeConfirmationHandler({
      rootElementSelector: `#${this.rootElementId}`,
      listenElements: (element) => element instanceof HTMLInputElement,
      showConfirmationCondition: () => this.ageFormHandler.isDirty(),
      onConfirm: (element) => {
        if (this.options.onConfirm instanceof Function) {
          this.options.onConfirm(element);
          this.notifyOnChangeSubscribers();
        }
      },
      onClose: (element) => {
        if (element instanceof HTMLInputElement) {
          this.formValidator.validateSingleInput(element);
        }
      },
    })
  }

  /**
   * @private
   */
  initializeElements() {
    this.rootElement = document.getElementById(this.rootElementId);
    this.groupTypeInputs = [...this.rootElement.querySelectorAll('input[type="checkbox"][name*="offer[recipients]"]')];
  }

  /**
   * @private
   */
  bind() {
    this.handleInputChange = this.handleInputChange.bind(this);
  }

  /**
   * @private
   */
  initializeListeners() {
    this.rootElement.addEventListener('change', this.handleInputChange);
  }

  /**
   * @private
   * @param event
   */
  handleInputChange(event) {
    if (event.target instanceof HTMLInputElement) {
      if (this.options.onChange instanceof Function) {
        this.options.onChange(event.target);
      }
      this.notifyOnChangeSubscribers();
    }
  }

  /**
   * @private
   * @returns {boolean}
   */
  hasSelectedAge() {
    return this.ageFormHandler.hasSelectedAge();
  }
}

export function createGroupVolunteeringTypeFormHandler(options = {}) {
  return new GroupVolunteeringTypeFormHandler(options);
}
