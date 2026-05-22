export class FiltersHelper {

    DESKTOP_BREAKPOINT = '1024px';

    closeFiltersBtnSelector = '[id=close-filters-btn]';

    showFiltersBtnSelector = '#show-filters-btn';

    constructor(filters) {
        this.filters = filters;
        this.closeFiltersBtn = document.querySelectorAll(this.closeFiltersBtnSelector);
    }

    init() {
        $(document).on('click', this.showFiltersBtnSelector, () => {
            this.show();
            this.closeFiltersBtn[0].focus();
        })
        this.closeFiltersBtn.forEach(element => {
            element.addEventListener('click', () => {
                this.hide();
            });
        });
        window.matchMedia(`(min-width: ${this.DESKTOP_BREAKPOINT})`).addEventListener('change', () => {
            this.hide();
        })
    }

    show() {
        this.filters.classList.remove('hidden');
        document.body.classList.add('overflow-hidden');
    }

    hide() {
        this.filters.classList.add('hidden');
        document.body.classList.remove('overflow-hidden');
    }
}

export function createFiltersHelper(filters) {
    return new FiltersHelper(filters);
}
