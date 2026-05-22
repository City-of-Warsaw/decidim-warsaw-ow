import {createBulkSelectionToggler} from "src/decidim/bulk_selection_toggler";

$(() => {

    const filesListSelector = '.table-list'
    const filesListElement = document.querySelector(filesListSelector);
    const $deleteFilesButton = $("#js-delete-files-action");

    createBulkSelectionToggler({
        checkboxSelector: '.js-check-all-file',
        checkboxAllSelector: '#js-check-all',
        wrapperElementSelector: filesListSelector,
        onCheckboxSelect: (event) => {
            const fileId = $(event.target).val();
            synchronizeHiddenInput(fileId, true);
            showDeleteFilesButton();
        },
        onCheckboxDeselect: (event) => {
            const fileId = $(event.target).val();
            synchronizeHiddenInput(fileId, false);
        },
        onAllCheckboxesSelected: () => {
            if (filesCount()) {
                showDeleteFilesButton();
            }
        },
        onAllCheckboxesDeselected: () => {
            hideDeleteFilesButton();
        }
    })

    const filesCount = () => {
        return filesListElement.querySelectorAll('tbody tr').length
    }

    const hideDeleteFilesButton = function() {
        $deleteFilesButton.addClass("hide");
    }

    const showDeleteFilesButton = function() {
        $deleteFilesButton.removeClass("hide");
    }

    const synchronizeHiddenInput = (fileId, checked) => {
        $(`.js-file-id-${fileId}`).prop("checked", checked);
    }
});
