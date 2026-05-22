import {createBulkSelectionToggler} from "src/decidim/bulk_selection_toggler";

$(() => {
    const newsListSelector = '.news-list'
    const newsListElement = document.querySelector(newsListSelector);
    const $deleteNewsButton = $("#js-delete-news-action");
    const $restoreNewsButton = $("#js-restore-news-action");

    createBulkSelectionToggler({
        checkboxSelector: '.js-check-all-news',
        checkboxAllSelector: '#js-check-all',
        wrapperElementSelector: newsListSelector,
        onCheckboxSelect: (event) => {
            const fileId = $(event.target).val();
            synchronizeHiddenInput(fileId, true);
            showDeleteNewsButton();
            showRestoreNewsButton();
        },
        onCheckboxDeselect: (event) => {
            const fileId = $(event.target).val();
            synchronizeHiddenInput(fileId, false);
        },
        onAllCheckboxesSelected: () => {
            if (newsCount()) {
                showDeleteNewsButton();
                showRestoreNewsButton();
            }
        },
        onAllCheckboxesDeselected: () => {
            hideDeleteNewsButton();
            hideRestoreNewsButton();
        }

    });

    const newsCount = () => {
        return newsListElement.querySelectorAll('tbody tr').length
    }

    const hideDeleteNewsButton = function () {
        $deleteNewsButton.addClass("hide");
    }

    const hideRestoreNewsButton = function () {
        $restoreNewsButton.addClass("hide");
    }

    const showDeleteNewsButton = function () {
        $deleteNewsButton.removeClass("hide");
    }

    const showRestoreNewsButton = function () {
        $restoreNewsButton.removeClass("hide");
    }

    const synchronizeHiddenInput = (newsId, checked) => {
        $(`.js-news-id-${newsId}`).prop("checked", checked);
    }
})
