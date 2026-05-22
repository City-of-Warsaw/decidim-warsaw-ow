import {OfferFormHandler} from "./offer_form_handler";
import {AddressLocationFormHandler} from "./address_location_form_handler";
import {DistrictsLocationFormHandler} from "./districts_location_form_handler";

export const LocationType = Object.freeze({
  Away: 'away',
  Districts: 'districts',
  ExactAddress: 'exact_address',
  Online: 'online'
});

export class LocationFormHandler extends OfferFormHandler {

  locationFormElement;

  /**
   * @private
   * @type {HTMLElement}
   */
  locationRootElement;

  /**
   * @private
   * @type {HTMLInputElement[]}
   */
  locationTypeRadioInputs;

  /**
   * @private
   * @type {String}
   */
  locationRootElementId = 'location-group';

  /**
   * @private
   * @type {AddressLocationFormHandler}
   */
  addressLocationFormHandler;

  /**
   * @private
   * @type {DistrictsLocationFormHandler}
   */
  districtsLocationFormHandler;

  constructor() {
    super();
    this.addressLocationFormHandler = new AddressLocationFormHandler({
      locationFormRootSelector: '#location_form',
      cityInputSelector: '#offer_address_city',
      postalCodeInputSelector: '#offer_address_postal_code',
      streetInputSelector: '#offer_address_street',
      buildingNumberInputSelector: '#offer_address_number',
      apartmentNumberInputSelector: '#offer_address_premises',
      districtSelectSelector: '#offer_address_district',
    });
    this.districtsLocationFormHandler = new DistrictsLocationFormHandler({
      allDistrictsInputSelector: '#offer_all_districts',
      districtsRootElementSelector: '#districts',
    })
    this.initializeElements();
    this.bind();
    this.initializeListeners();
    this.initialize();
  }

  isAddressFormSelected() {
    return this.locationTypeRadioInputs.some(input => input.checked && [LocationType.ExactAddress, LocationType.Away].indexOf(input.value) !== -1);
  }

  isAwayTypeSelected() {
    return this.locationTypeRadioInputs.some(input => input.checked && input.value === LocationType.Away);
  }

  /**
   * @private
   */
  bind() {
    this.handleLocationTypeInputChange = this.handleLocationTypeInputChange.bind(this);
  }

  /**
   * @private
   */
  initialize() {
    this.addressLocationFormHandler.setFieldsRequired(this.isAddressFormSelected(), this.isAwayTypeSelected());
  }

  /**
   * @private
   */
  initializeElements() {
    this.locationRootElement = document.getElementById(this.locationRootElementId);
    this.locationFormElement = document.getElementById('location_form');
    this.locationTypeRadioInputs = [...this.locationRootElement.querySelectorAll('input[type="radio"][name="offer[location_type]"]')];
  }

  /**
   * @private
   */
  initializeListeners() {
    this.locationRootElement.addEventListener('change', this.handleLocationTypeInputChange)
  }

  /**
   *
   * @param event {Event}
   */
  handleLocationTypeInputChange(event) {
    const target = event.target;
    if (!(target instanceof HTMLInputElement) || target.type !== 'radio') {
      return;
    }
    const isExactAddress = target.value === LocationType.ExactAddress;
    const isDistricts = target.value === LocationType.Districts;
    const isAway = target.value === LocationType.Away;
    this.addressLocationFormHandler.setAddressSelected(isExactAddress || isAway, isAway);
    this.districtsLocationFormHandler.setDistrictsSelected(isDistricts)
  }
}

export function createLocationFormHandler() {
  return new LocationFormHandler();
}