import {OfferFormHandler} from "./offer_form_handler";
import FormValidator from "src/decidim/controllers/form_validator/form_validator"
import {refreshControlValidation} from "../offer_form_helpers";

export class DistrictsLocationFormHandler extends OfferFormHandler {

  /**
   * @private
   * @type {HTMLInputElement}
   */
  allDistrictsInput;

  /**
   * @private
   * @type {HTMLInputElement[]}
   */
  districtsCheckboxInputs = [];

  /**
   * @private
   * @type {HTMLElement}
   */
  districtsRootElement;

  /**
   * @private
   * @type {FormValidator}
   */
  formValidator

  constructor(options = {}) {
    super();
    this.formValidator = Stimulus.getControllerForElementAndIdentifier(this.form, 'form-validator').formValidator;
    this.options = options;
    this.bind();
    this.initializeElements();
    this.initializeListeners();
    this.updateSelectAllDistrictsInput();
  }

  setDistrictsSelected(selected) {
    if (this.districtsRootElement) {
      this.districtsRootElement.classList.toggle('hidden', !selected);
    }
    this.districtsCheckboxInputs.forEach(input => {
      input.required = selected;
      if (!selected) {
        input.checked = false;
      }
    });
    refreshControlValidation(this.formValidator, this.districtsCheckboxInputs, { ignore: !selected });
  }

  /**
   * @private
   */
  bind() {
    this.handleSelectAllDistrictsInputChange = this.handleSelectAllDistrictsInputChange.bind(this);
    this.handleDistrictInputChange = this.handleDistrictInputChange.bind(this);
  }

  /**
   * @private
   */
  initializeListeners() {
    if (this.allDistrictsInput) {
      this.allDistrictsInput.addEventListener('change', this.handleSelectAllDistrictsInputChange);
    }
    if (this.districtsRootElement) {
      this.districtsRootElement.addEventListener('change', this.handleDistrictInputChange);
    }
  }

  /**
   * @private
   */
  initializeElements() {
    this.districtsRootElement = document.querySelector(this.options.districtsRootElementSelector);
    if (this.districtsRootElement) {
      this.districtsCheckboxInputs = [...this.districtsRootElement.querySelectorAll('input[type="checkbox"][name="offer[districts][]"]')];
    }
    if (this.options.allDistrictsInputSelector) {
      this.allDistrictsInput = document.querySelector(this.options.allDistrictsInputSelector);
    }
  }

  /**
   * @private
   */
  handleDistrictInputChange(event) {
    const target = event.target;
    if (!(target instanceof HTMLInputElement) || target.type !== 'checkbox' || target === this.allDistrictsInput) {
      return;
    }
    if (this.allDistrictsInput) {
      this.allDistrictsInput.checked = this.districtsCheckboxInputs.every(input => input.checked);
    }
  }

  /**
   * @private
   */
  handleSelectAllDistrictsInputChange() {
    if (this.allDistrictsInput) {
      const allDistrictsChecked = this.districtsCheckboxInputs.every(input => input.checked);
      this.districtsCheckboxInputs.forEach(input => input.checked = !allDistrictsChecked);
    }
  }

  updateSelectAllDistrictsInput() {
    this.allDistrictsInput.checked = this.districtsCheckboxInputs.every(input => input.checked);
  }
}

export function createDistrictsLocationFormHandler(options = {}) {
  return new DistrictsLocationFormHandler(options)
}
