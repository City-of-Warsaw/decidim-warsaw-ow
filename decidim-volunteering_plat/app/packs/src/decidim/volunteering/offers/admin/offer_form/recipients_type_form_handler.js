import {createFormFieldChangeConfirmationHandler} from "./form_field_change_confirmation_handler";
import {AgeFormHandler} from "./age_form_handler";
import {GroupVolunteeringTypeFormHandler} from "./group_volunteering_type_form_handler";
import {GroupSizeFormHandler} from "./group_size_form_handler";
import {OfferFormHandler} from "./offer_form_handler";
import {PositionsFormHandler} from "./positions_form_handler";
import {VolunteersManagementModulesFormHandler} from "./volunteers_management_modules_form_handler";

export class RecipientsTypeFormHandler extends OfferFormHandler {

  /**
   * @private
   * @type {AgeFormHandler}
   */
  ageFormHandler;

  /**
   * @private
   * @type {GroupSizeFormHandler}
   */
  groupSizeFormHandler;

  /**
   * @private
   * @type {GroupVolunteeringTypeFormHandler}
   */
  groupVolunteeringTypeFormHandler;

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
   * @type {HTMLElement}
   */
  recipientsTypeGroup = document.getElementById('recipients-type-group');

  /**
   * @private
   * @type {HTMLInputElement[]}
   */
  recipientsTypeInputs = [...this.recipientsTypeGroup.querySelectorAll('[name*="offer[recipients_type]"]:not([type="hidden"])')];

  /**
   * @private
   */
  rootElementId = 'recipients-type-group'

  /**
   * @type {HTMLElement}
   */
  rootElement;

  constructor(options = {}) {
    super();
    this.initializeElements();
    this.bind();
    this.initializeListeners();
    this.options = options;
  }

  initialize(ageFormHandler, groupSizeFormHandler, groupVolunteeringTypeFormHandler, positionsFormHandler, volunteersManagementFormHandler) {
    this.ageFormHandler = ageFormHandler;
    this.groupSizeFormHandler = groupSizeFormHandler;
    this.groupVolunteeringTypeFormHandler = groupVolunteeringTypeFormHandler;
    this.positionsFormHandler = positionsFormHandler;
    this.volunteersManagementFormHandler = volunteersManagementFormHandler;
    this.createFormFieldChangeConfirmation();
  }

  isGroupsRecipientTypeSelected() {
    return this.recipientsTypeInputs.some(input => input.value === 'groups' && input.checked);
  }

  isIndividualRecipientTypeSelected() {
    return this.recipientsTypeInputs.some(input => input.value === 'individuals' && input.checked);
  }

  /**
   * @private
   */
  bind() {
    this.handleRecipientTypeChange = this.handleRecipientTypeChange.bind(this);
  }

  /**
   * @private
   */
  initializeElements() {
    this.rootElement = document.getElementById(this.rootElementId);
  }

  /**
   * @private
   */
  initializeListeners() {
    this.rootElement.addEventListener('change', this.handleRecipientTypeChange);
  }

  /**
   * @private
   * @param event {Event}
   */
  handleRecipientTypeChange(event) {
    if (event.target instanceof HTMLInputElement) {
      if (this.options.onChange instanceof Function) {
        this.options.onChange(event.target);
      }
      if (this.options.onGroupsSelected instanceof Function && this.isGroupsRecipientTypeSelected()) {
        this.options.onGroupsSelected();
      }
      if (this.options.onIndividualsSelected instanceof Function && this.isIndividualRecipientTypeSelected()) {
        this.options.onIndividualsSelected();
      }
      this.notifyOnChangeSubscribers();
    }
  }

  /**
   * @private
   */
  createFormFieldChangeConfirmation() {
    return createFormFieldChangeConfirmationHandler({
      rootElementSelector: `#${this.rootElementId}`,
      listenElements: (element) => element instanceof HTMLInputElement,
      showConfirmationCondition: () => this.confirmationCondition()
    });
  }

  /**
   * @private
   */
  confirmationCondition() {
    const ageSelected = this.ageFormHandler.hasSelectedAge();

    if (this.isGroupsRecipientTypeSelected()) {
      return ageSelected ||
        this.positionsFormHandler.hasSelectedOption() ||
        this.volunteersManagementFormHandler.hasSelectedOption();
    }
    if (this.isIndividualRecipientTypeSelected()) {
      return ageSelected ||
        this.groupVolunteeringTypeFormHandler.hasSelectedGroupType() ||
        this.groupSizeFormHandler.hasValue();
    }
  }
}

export function createRecipientsTypeFormHandler(positionsFormHandler, options = {}) {
  return new RecipientsTypeFormHandler(positionsFormHandler, options);
}