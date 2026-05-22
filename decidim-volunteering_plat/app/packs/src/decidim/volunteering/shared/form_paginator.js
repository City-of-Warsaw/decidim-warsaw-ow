export class FormPaginator {
    constructor(rootElement, options = {}) {
        this.nextPageButton = rootElement.querySelector(options.nextButtonSelector);
        this.previousPageButton = rootElement.querySelector(options.previousButtonSelector);
        this.maxPageNumber = options.maxPageNumber;
        this.nextPageChange = options.nextPageChange;
        this.previousPageChange = options.previousPageChange;
        this.pageChange = options.pageChange;
        this.currentPage = options.currentPage || 1;
        this.canGoNext = options.canGoNext;

        this.handleNextPageButtonClick = this.handleNextPageButtonClick.bind(this);
        this.handlePreviousPageButtonClick = this.handlePreviousPageButtonClick.bind(this);

        if (this.nextPageButton) {
            this.nextPageButton.addEventListener('click', this.handleNextPageButtonClick);
        }
        if (this.previousPageButton) {
            this.previousPageButton.addEventListener('click', this.handlePreviousPageButtonClick);
        }
    }

    getCurrentPage() {
        return this.currentPage;
    }

    isFirstPage() {
        return this.currentPage === 1;
    }

    isLastPage() {
        return this.currentPage === this.maxPageNumber;
    }

    nextPage() {
        if (this.canGoNext()) {
            this.setPage(this.currentPage + 1);
        }
    }

    canGoNext() {
        if (this.canGoNext instanceof Function) {
            return this.canGoNext();
        }
        return true;
    }

    previousPage() {
        this.setPage(this.currentPage - 1);
    }

    setPage(number) {
        if (number < 1) {
            number = 1;
        } else if (number > this.maxPageNumber) {
            number = this.maxPageNumber
        }
        this.currentPage = number;
        if (this.pageChange instanceof Function) {
            this.pageChange(number);
        }
        this.updateNavigationButtons();
    }

    handleNextPageButtonClick() {
        if (this.currentPage >= this.maxPageNumber) {
            return;
        }
        this.nextPage();
        if (this.nextPageChange instanceof Function) {
            this.nextPageChange(this.currentPage);
        }
    }

    handlePreviousPageButtonClick() {
        if (this.currentPage <= 1) {
            return;
        }
        this.previousPage();
        if (this.previousPageChange instanceof Function) {
            this.previousPageChange(this.currentPage);
        }
    }

    updateNavigationButtons() {
        this.previousPageButton.classList.toggle('!hidden', this.isFirstPage());
        this.previousPageButton.disabled = this.isFirstPage();
        this.nextPageButton.classList.toggle('!hidden', this.isLastPage());
        this.nextPageButton.disabled = this.isLastPage();
    }
}

export function createFormPaginator(rootElement, options = {}) {
    return new FormPaginator(rootElement, options);
}