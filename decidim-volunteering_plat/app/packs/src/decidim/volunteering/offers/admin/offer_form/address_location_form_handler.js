import {OfferFormHandler} from "./offer_form_handler";
import {createLocationMapPreview} from "src/decidim/location_map_preview";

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
    this.cityInput.disabled = !isAway;
    this.cityInput.value = EXACT_ADDRESS_CITY;
    this.districtSelect.disabled = isAway;
    this.districtSelect.parentElement.classList.toggle('hidden', isAway);
    this.setFieldsRequired(selected, isAway);

    if (isAway) {
      this.cityInput.value = '';
      this.districtSelect.value = '';
    }

    if (!selected) {
      this.cityInput.value = '';
      this.streetInput.value = '';
      this.buildingNumberInput.value = '';
      this.apartmentNumberInput.value = '';
      this.postalCodeInput.value = '';
      this.districtSelect.value = '';
    }
    this.locationPreview.updatePreviewButtonState();
  }

  setFieldsRequired(required, isAway = false) {
    this.streetInput.required = required;
    this.buildingNumberInput.required = required;
    this.postalCodeInput.required = required;
    this.cityInput.required = isAway && required;
    this.districtSelect.required = !isAway && required;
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