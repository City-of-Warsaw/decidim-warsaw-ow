import {OfferFormHandler} from "./offer_form_handler";
import {GroupVolunteeringTypeFormHandler} from "./group_volunteering_type_form_handler";
import {RecipientsTypeFormHandler} from "./recipients_type_form_handler";

const AgeOption = {
  AnyAge: 0,
  Age13: 13,
  Age16: 16,
  Age18: 18,
}

export class AgeFormHandler extends OfferFormHandler {

  /**
   * @type { HTMLElement }
   */
  ageDisclaimerElement;

  /**
   * @type { HTMLElement }
   */
  ageGroupElement;

  /**
   * @type {HTMLInputElement[]}
   */
  ageInputs;

  /**
   * @private
   * @type {string[]}
   */
  disabledRadioClasses = ['opacity-50', 'cursor-not-allowed'];

  /**
   * @type {GroupVolunteeringTypeFormHandler}
   */
  groupVolunteeringTypeFormHandler;

  /**
   * @type {RecipientsTypeFormHandler}
   */
  recipientsTypeFormHandler;

  fieldTouched = false;

  constructor(groupVolunteeringTypeFormHandler,
              recipientsTypeFormHandler,
              options = {}) {
    super();
    this.options = options;
    this.recipientsTypeFormHandler = recipientsTypeFormHandler;
    this.groupVolunteeringTypeFormHandler = groupVolunteeringTypeFormHandler;
    this.initializeElements();
    this.bindEvents();
    this.initializeListeners();
  }

  clearValidationErrors() {
    this.ageGroupElement.querySelectorAll('.form-error.is-visible').forEach(error => error.classList.remove('is-visible'));
    this.ageInputs.forEach(input => {
      input.classList.remove('is-invalid-input');
      input.setAttribute('aria-invalid', 'false');
      input.removeAttribute('data-invalid');
    })
  }

  reset() {
    this.uncheckInputs();
    this.enableInputs();
    this.setDisclaimerVisibility(false);
    this.updateEighteenAgeInputVisibility();
  }

  enableInputs() {
    this.ageInputs.forEach(input => input.disabled = false);
  }

  getEighteenAgeInput() {
    return this.ageInputs.find(input => input.value === AgeOption.Age18.toString());
  }

  hasSelectedAge() {
    return this.ageInputs.some(input => input.checked);
  }

  canSelectVolunteerAge() {
    if (!this.recipientsTypeFormHandler.isGroupsRecipientTypeSelected()) {
      return true;
    }
    const selectionCount = this.groupVolunteeringTypeFormHandler.getSelectionCount();
    if (selectionCount > 1 || selectionCount === 0) {
      return true;
    }
    return !this.groupVolunteeringTypeFormHandler.isFamilyGroupSelected();
  }

  setDisclaimerVisibility(visible) {
    this.ageDisclaimerElement.classList.toggle('hidden', !visible);
    this.ageInputs.forEach(input => {
      if (visible) {
        input.setAttribute('aria-describedby', 'age-disclaimer');
      } else {
        input.removeAttribute('aria-describedby');
      }
      this.disabledRadioClasses.forEach(value => {
        input.ariaReadOnly = visible ? 'true' : 'false';
        input.parentElement.classList.toggle(value, visible)
      });
    })
  }

  selectAnyAgeOption() {
    const anyAgeInput = this.ageInputs.find(input => input.value === AgeOption.AnyAge.toString());
    anyAgeInput.checked = true;
  }

  /**
   *
   * @param input {HTMLInputElement}
   */
  uncheckInput(input) {
    input.checked = false;
  }

  uncheckInputs() {
    this.ageInputs.forEach(input => this.uncheckInput(input));
  }
  /**
   * @private
   */
  bindEvents() {
    this.handleGroupTypeChange = this.handleGroupTypeChange.bind(this);
    this.handleRecipientsTypeChange = this.handleRecipientsTypeChange.bind(this);
    this.handleAgeClickEvent = this.handleAgeClickEvent.bind(this);
  }

  /**
   * @private
   */
  initializeElements() {
    this.ageDisclaimerElement = document.getElementById('age-disclaimer');
    this.ageGroupElement = document.getElementById('age-selection-container');
    this.ageInputs = [...this.ageGroupElement.querySelectorAll('input[type="radio"]')];
  }

  /**
   * @private
   */
  initializeListeners() {
    this.groupVolunteeringTypeFormHandler.registerOnChangeCallback(this.handleGroupTypeChange);
    this.recipientsTypeFormHandler.registerOnChangeCallback(this.handleRecipientsTypeChange);
    this.ageGroupElement.addEventListener('click', this.handleAgeClickEvent, { capture: true });
  }

  /**
   * @private
   * @param event {Event}
   */
  handleAgeClickEvent(event) {
    if (!event.target instanceof HTMLInputElement) {
      return;
    }
    if (this.groupVolunteeringTypeFormHandler.isFamilyGroupSelected() &&
      this.groupVolunteeringTypeFormHandler.getSelectionCount() === 1) {
      event.preventDefault();
      event.stopPropagation();
    }
  }

  /**
   * @private
   */
  handleGroupTypeChange() {
    const ageSelectable = this.canSelectVolunteerAge();
    this.setDisclaimerVisibility(!ageSelectable);
    this.updateEighteenAgeInputVisibility();

    if (!ageSelectable) {
      this.selectAnyAgeOption();
    } else {
      this.reset();
      this.clearValidationErrors();
    }
  }

  handleRecipientsTypeChange() {
    this.reset();
  }

  isDirty() {
    return this.hasSelectedAge() && this.ageInputs.every(input => input.ariaReadOnly === 'false');
  }

  updateEighteenAgeInputVisibility() {
    const hidden = this.recipientsTypeFormHandler.isGroupsRecipientTypeSelected()
      && this.groupVolunteeringTypeFormHandler.hasSelectedGroupType()
      && !this.groupVolunteeringTypeFormHandler.isEmployeesGroupSelected();
    this.getEighteenAgeInput().parentElement.classList.toggle('!hidden', hidden)
  }
}

export function createAgeFormHandler(groupVolunteeringTypeFormHandler, recipientsTypeFormHandler) {
  return new AgeFormHandler(groupVolunteeringTypeFormHandler, recipientsTypeFormHandler);
}