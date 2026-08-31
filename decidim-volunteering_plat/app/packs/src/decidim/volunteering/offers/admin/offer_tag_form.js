import { createBulkSelectionToggler } from "src/decidim/bulk_selection_toggler";
import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';
import { createOfferVolunteersSearch, initVolunteerAddButton } from 'src/decidim/volunteering/offers/admin/offer_volunteers_search';

$(() => {
    const form = document.getElementById('offer-tag-form');
    const hiddenInputIdPrefix = 'offer_tag_tag_members_';
    const checkboxSelector = '#tag-members-table tbody .js-check-all-members:not(:disabled)';
    const assignedVolunteersContainerSelector = '#assigned-volunteers';
    const assignedVolunteersContainer = document.querySelector(assignedVolunteersContainerSelector);

    createFormSubmitGuard(form, { formActionsRoot: '.form-actions' });

    createOfferVolunteersSearch();

    const resultsContainer = document.getElementById('volunteer-search-results');
    const serverSideDataElement = document.getElementById('js-server-side-data');
    const serverSideData = JSON.parse(serverSideDataElement.textContent);
    const applicationIds = [...serverSideData.pendingAssignmentIds, ...serverSideData.persistedAssignmentIds];

    initVolunteerAddButton({
        resultsContainer,
        assignedIds: applicationIds,
        assignedVolunteersContainerSelector,
        hiddenInputsContainerSelector: '#volunteers-all-selections',
        hiddenInputName: 'offer_tag[tag_members][]',
        hiddenInputId: hiddenInputIdPrefix
    });

    const getEnabledRowCheckboxes = () => document.querySelectorAll(checkboxSelector);

    const syncVisibleCheckboxesToHidden = () => {
        getEnabledRowCheckboxes().forEach((checkbox) => {
            const hiddenCheckbox = document.getElementById(`${hiddenInputIdPrefix}${checkbox.value}`);
            if (hiddenCheckbox) {
                hiddenCheckbox.checked = checkbox.checked;
            }
        });
    };

    const updateCheckAllState = () => {
        const checkAllCheckbox = document.getElementById('js-check-all');
        if (!checkAllCheckbox) {
            return;
        }

        const checkboxes = [...getEnabledRowCheckboxes()];
        checkAllCheckbox.checked = checkboxes.length > 0 && checkboxes.every((checkbox) => checkbox.checked);
    };

    const bulkSelectionToggler = createBulkSelectionToggler({
        checkboxSelector,
        checkboxAllSelector: '#js-check-all',
        wrapperElementSelector: assignedVolunteersContainerSelector,
        onCheckChange: updateCheckAllState,
        onAllCheckboxesSelected: syncVisibleCheckboxesToHidden,
        onAllCheckboxesDeselected: syncVisibleCheckboxesToHidden
    });

    if (assignedVolunteersContainer) {
        assignedVolunteersContainer.addEventListener('change', (event) => {
            if (event.target.matches('tbody .js-check-all-members')) {
                updateCheckAllState();
            }
        });
    }

    updateCheckAllState();

    document.addEventListener('volunteers:pageChange', () => {
        bulkSelectionToggler.$checkAllCheckbox.off('change');
        bulkSelectionToggler.$checkAllCheckbox = $('#js-check-all');
        bulkSelectionToggler.handleCheckboxAllChange();
        updateCheckAllState();
    });
});
