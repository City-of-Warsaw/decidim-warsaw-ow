export class BulkSelectionToggler {
    constructor(options) {
        this.checkboxAllSelector = options.checkboxAllSelector;
        this.checkboxSelector = options.checkboxSelector;
        this.wrapperElementSelector = options.wrapperElementSelector;
        this.onCheckboxSelect = options.onCheckboxSelect;
        this.onCheckboxDeselect = options.onCheckboxDeselect;
        this.onAllCheckboxesSelected = options.onAllCheckboxesSelected;
        this.onAllCheckboxesDeselected = options.onAllCheckboxesDeselected;
        this.onCheckAll = options.onCheckAll;

        this.$checkAllCheckbox = $(this.checkboxAllSelector);
        this.$wrapperElement = $(this.wrapperElementSelector);

        this.handleCheckboxAllChange();
        this.handleCheckboxChange();
    }

    allCheckboxesCount() {
        return $(this.checkboxSelector).length
    }

    handleCheckboxAllChange() {
        this.$checkAllCheckbox.on('change', event => {
            $(this.checkboxSelector).prop("checked", $(event.target).prop("checked"));

            if ($(event.target).prop("checked")) {
                this.onAllCheckboxesSelected && this.onAllCheckboxesSelected()
            } else {
                this.onAllCheckboxesDeselected && this.onAllCheckboxesDeselected();
            }
        });
    }

    handleCheckboxChange() {
        this.$wrapperElement.on("change", this.checkboxSelector, (event) => {
            const checked = $(event.target).prop("checked")

            if (checked === false) {
                this.$checkAllCheckbox.prop("checked", false);
            }

            if (this.selectedCheckboxesCount() === this.allCheckboxesCount()) {
                this.$checkAllCheckbox.prop("checked", true);
                this.onCheckAll && this.onCheckAll();
            }

            if (checked) {
                this.onCheckboxSelect && this.onCheckboxSelect(event)
            } else {
                this.onCheckboxDeselect && this.onCheckboxDeselect(event);
            }

            if (this.selectedCheckboxesCount() === 0) {
                this.onAllCheckboxesDeselected && this.onAllCheckboxesDeselected();
            }
        });
    }

    selectedCheckboxesCount() {
        return this.$wrapperElement.find(`${this.checkboxSelector}:checked`).length
    }
}

export function createBulkSelectionToggler(options) {
    return new BulkSelectionToggler(options);
}
