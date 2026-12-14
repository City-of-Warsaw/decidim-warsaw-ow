import {OfferFormHandler} from "./offer_form_handler";
import {createLocationMapPreview} from "src/decidim/location_map_preview";
import {refreshControlValidation} from "../offer_form_helpers";

const EXACT_ADDRESS_CITY = 'Warszawa';

export class AddressLocationFormHandler extends OfferFormHandler {

  /**
   * @private
   * @type {HTMLInputElement}
   */
  apartmentNumberInput;

  /**
   * @private
   * @type {HTMLInputElement}
   */
  buildingNumberInput;

  /**
   * @private
   * @type {HTMLInputElement}
   */
  cityInput;

  /**
   * @private
   * @type {HTMLSelectElement}
   */
  districtSelect;

  /**
   * @private
   * @type {HTMLInputElement}
   */
  postalCodeInput;

  /**
   * @private
   * @type {HTMLInputElement}
   */
  streetInput;

  /**
   * @private
   * @type {HTMLElement}
   */
  locationFormRootElement;

  constructor(options) {
    super();
    this.options = options;
    this.initializeElements();
    this.initializeLocationPreview();
  }

  /**
   *
   * @param selected {boolean}
   * @param isAway {boolean}
   */
  setAddressSelected(selected, isAway = false) {
    this.locationFormRootElement.classList.toggle('hidden', !selected);
    this.locationFormRootElement.classList.toggle('flex', selected);
    this.cityInput.value = selected && !isAway ? EXACT_ADDRESS_CITY : '';

    if (isAway) {
      this.districtSelect.value = '';
    }

    if (!selected) {
      this.streetInput.value = '';
      this.buildingNumberInput.value = '';
      this.apartmentNumberInput.value = '';
      this.postalCodeInput.value = '';
      this.districtSelect.value = '';
    }
    this.applyAddressControlState(selected, isAway, true);
    this.locationPreview.updatePreviewButtonState();
  }

  setFieldsRequired(required, isAway = false) {
    this.applyAddressControlState(required, isAway, false);
  }

  /**
   * @private
   * @param {boolean} selected
   * @param {boolean} isAway
   * @param {boolean} toggleDistrictVisibility
   */
  applyAddressControlState(selected, isAway, toggleDistrictVisibility) {
    const controls = [
      { input: this.streetInput, required: selected, disabled: false },
      { input: this.buildingNumberInput, required: selected, disabled: false },
      { input: this.postalCodeInput, required: selected, disabled: false },
      { input: this.cityInput, required: isAway && selected, disabled: !isAway },
      { input: this.districtSelect, required: !isAway && selected, disabled: isAway }
    ];

    if (toggleDistrictVisibility) {
      controls.forEach(({ input }) => {
        input.disabled = false;
      });
    }

    controls.forEach(({ input, required }) => {
      input.required = required;
    });

    const inactiveControls = controls.filter(({ required }) => !required).map(({ input }) => input);
    const activeControls = controls.filter(({ required }) => required).map(({ input }) => input);
    refreshControlValidation(this.getFormValidator(), inactiveControls, { ignore: true });
    refreshControlValidation(this.getFormValidator(), activeControls, { ignore: false });

    if (toggleDistrictVisibility) {
      controls.forEach(({ input, disabled }) => {
        input.disabled = disabled;
      });
      this.districtSelect.parentElement.classList.toggle('hidden', isAway);
    }
  }

  /**
   * @private
   */
  initializeElements() {
    this.locationFormRootElement = document.querySelector(this.options.locationFormRootSelector);
    this.cityInput = document.querySelector(this.options.cityInputSelector);
    this.postalCodeInput = document.querySelector(this.options.postalCodeInputSelector);
    this.streetInput = document.querySelector(this.options.streetInputSelector);
    this.buildingNumberInput = document.querySelector(this.options.buildingNumberInputSelector);
    this.apartmentNumberInput = document.querySelector(this.options.apartmentNumberInputSelector);
    this.districtSelect = document.querySelector(this.options.districtSelectSelector);
  }

  /**
   * @private
   */
  initializeLocationPreview() {
    this.locationPreview = createLocationMapPreview({
      mapControllerId: 'location-preview-map',
      previewDialogId: 'location-map-dialog',
      previewDialogTriggerSelector: '#show-location-preview-btn',
      locationNotFoundDialogId: 'location-not-found-dialog',
      streetInputSelector: '#offer_address_street',
      buildingNumberInputSelector: '#offer_address_number',
      postalCodeInputSelector: '#offer_address_postal_code',
      cityInputSelector: '#offer_address_city',
      districtSelector: '#offer_address_district',
      dataMismatchMessageSelector: '#location-data-mismatch-message'
    });
  }
}