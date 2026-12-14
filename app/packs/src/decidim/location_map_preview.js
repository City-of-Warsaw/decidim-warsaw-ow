import {withAdminLocale} from "./locale_path";

export class LocationMapPreview {
    constructor(options = {}) {
        this.mapControllerId = options.mapControllerId;
        this.locationNotFoundDialogId = options.locationNotFoundDialogId;
        this.previewDialogId = options.previewDialogId;
        this.previewDialogTriggerElement = document.querySelector(options.previewDialogTriggerSelector);
        this.streetInput = document.querySelector(options.streetInputSelector);
        this.buildingNumberInput = document.querySelector(options.buildingNumberInputSelector);
        this.postalCodeInput = document.querySelector(options.postalCodeInputSelector);
        this.cityInput = document.querySelector(options.cityInputSelector);
        this.districtSelect = document.querySelector(options.districtSelector);
        this.dataMismatchMessage = document.querySelector(options.dataMismatchMessageSelector)
        this.options = options;
        this.fetchInProgress = false;
        this.currentDialog = null;

        this.bindEventListeners();
        this.initListeners();
        this.updatePreviewButtonState();
    }

    canSearch() {
        return this.streetName !== "" && this.buildingNumber !== "" && this.postalCode !== "" && this.city !== "";
    }

    async show() {
        if (this.fetchInProgress || !this.canSearch()) {
            return;
        }
        this.previewDialogTriggerElement.disabled = true;
        this.fetchInProgress = true;
        this.showSpinner();
        const data = await this.fetchAddressCoordinates();
        if (data) {
            this.updateMap(data.data);
            this.previewDialog.open();
            this.currentDialog = this.previewDialog;
            this.markDifferentControls(data.data);
        } else {
            this.locationNotFoundDialog.open();
            this.currentDialog = this.locationNotFoundDialog;
        }
        this.previewDialogTriggerElement.disabled = false;
        this.fetchInProgress = false;
        this.hideSpinner();
    }

    hide() {
        if (this.currentDialog) {
            this.currentDialog.close();
        }
    }

    updateMap(data) {
        const {lat, lon, address: {city, postcode, road, suburb, house_number}} = data;
        const marker = {
            latitude: lat,
            longitude: lon,
            city, postalCode: postcode, street: road, district: suburb, buildingNumber: house_number
        }
        if (this.mapController.markerClusters) {
            this.mapController.clearMarkers();
        }
        this.mapController.addMarkers([marker]);
    }

    getSelectedDistrictLabel() {
        return [...this.districtSelect].find(item => item.value === this.districtSelect.value).label;
    }

    hasDifferentData(data) {
        return Object.keys(this.geocodingFieldsMap)
        .some(key => this.geocodingFieldsMap[key].value !== data.address[key]);
    }

    markDifferentControls(data) {
        if (!data) {
            return;
        }
        const fields = this.geocodingFieldsMap;
        Object.keys(fields).filter(key => fields[key]).forEach(key => {
            if (data.address[key] !== fields[key].value) {
                fields[key].element.classList.add(...this.mismatchClassNames);
                this.dataMismatchMessage.classList.remove('hidden');
            } else {
                fields[key].element.classList.remove(...this.mismatchClassNames);
                this.dataMismatchMessage.classList.add('hidden');
            }
        });
        this.dataMismatchMessage.classList.toggle('hidden', !this.hasDifferentData(data));
    }

    updatePreviewButtonState() {
        if (this.previewDialogTriggerElement) {
            this.previewDialogTriggerElement.disabled = !this.canSearch();
        }
    }

    get buildingNumber() {
        return this.buildingNumberInput.value;
    }

    get city() {
        return this.cityInput.value;
    }

    get geocodingFieldsMap() {
        return {
            city: {element: this.cityInput, value: this.cityInput.value},
            postcode: {element: this.postalCodeInput, value: this.postalCodeInput.value},
            road: {element: this.streetInput, value: this.streetInput.value},
            suburb: {element: this.districtSelect, value: this.getSelectedDistrictLabel()}
        }
    }

    get locationNotFoundDialog() {
        return window.Decidim.currentDialogs[this.locationNotFoundDialogId];
    }

    get mapController() {
        return $(document.getElementById(this.mapControllerId)).data('map-controller');
    }

    get mismatchClassNames() {
        return ['!border-tertiary-800', '!border-2'];
    }

    get postalCode() {
        return this.postalCodeInput.value;
    }

    get previewDialog() {
        return window.Decidim.currentDialogs[this.previewDialogId];
    }

    get streetName() {
        return this.streetInput.value;
    }

    /**
     * @private
     * @return {Promise<any>}
     */
    async fetchAddressCoordinates() {
        const url = new URL(location.origin + withAdminLocale("/admin/volunteering/utils/geocoding/geocode"));
        const searchParams = url.searchParams;
        searchParams.set('street', `${this.streetInput.value} ${this.buildingNumberInput.value}`);
        searchParams.set('city', this.cityInput.value);
        searchParams.set('postal_code', this.postalCodeInput.value);
        try {
            const result = await fetch(url);
            return result.json();
        } catch (error) {
            console.log('Cannot fetch address coordinates: ', error.message);
        }
    }

    /**
     * @private
     */
    bindEventListeners() {
        this.handleShowLocationPreview = this.handleShowLocationPreview.bind(this);
        this.handleElementChange = this.handleElementChange.bind(this);
    }

    /**
     * @private
     * @param event
     */
    handleElementChange(event) {
        this.updatePreviewButtonState();
        event.target.classList.remove(...this.mismatchClassNames);
    }

    /**
     * @private
     * @return {Promise<void>}
     */
    async handleShowLocationPreview() {
        await this.show();
    }

    /**
     * @private
     */
    initListeners() {
        if (this.previewDialogTriggerElement) {
            this.previewDialogTriggerElement.addEventListener('click', this.handleShowLocationPreview);
        }
        [this.streetInput, this.buildingNumberInput, this.postalCodeInput, this.cityInput]
        .filter(input => input)
        .forEach(input => input.addEventListener('input', this.handleElementChange));
        if (this.districtSelect) {
            this.districtSelect.addEventListener('change', this.handleElementChange);
        }
    }

    /**
     * @private
     */
    hideSpinner() {
        this.previewDialogTriggerElement.classList.remove('spinner-container');
    }

    /**
     * @private
     */
    showSpinner() {
        this.previewDialogTriggerElement.classList.add('spinner-container');
    }
}

export function createLocationMapPreview(options) {
    return new LocationMapPreview(options);
}
