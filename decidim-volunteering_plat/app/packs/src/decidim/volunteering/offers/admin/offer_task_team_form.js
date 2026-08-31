import { createBulkSelectionToggler } from "src/decidim/bulk_selection_toggler";
import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';
import { createOfferVolunteersSearch, initVolunteerAddButton } from 'src/decidim/volunteering/offers/admin/offer_volunteers_search';

$(() => {
    const form = document.getElementById('offer-task-team-form');
    const taskTeamLeaderSelect = document.getElementById('offer_task_team_leader');
    const hiddenInputIdPrefix = 'offer_task_team_task_team_members_';
    const checkboxSelector = '#task-team-members-table tbody .js-check-all-members:not(:disabled)';
    const assignedVolunteersContainerSelector = '#task-team-assigned-members';
    const assignedVolunteersContainer = document.querySelector(assignedVolunteersContainerSelector);

    createFormSubmitGuard(form, { formActionsRoot: '.form-actions' });

    createOfferVolunteersSearch();

    const resultsContainer = document.getElementById('volunteer-search-results');

    const assignedIds = Array.from(
        document.querySelectorAll('.js-task-team-member')
    ).map(input => parseInt(input.value));

    initVolunteerAddButton({
        resultsContainer,
        assignedIds,
        assignedVolunteersContainerSelector,
        hiddenInputsContainerSelector: '#volunteers-all-selections',
        hiddenInputName: 'offer_task_team[task_team_members][]',
        hiddenInputId: hiddenInputIdPrefix,
        onAdd: (row) => {
            const checkbox = row.querySelector('input[type="checkbox"]');
            addLeaderOption(checkbox.value, buildFullName(row));
        }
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

    const syncLeaderVisibilityFromVisibleCheckboxes = () => {
        getEnabledRowCheckboxes().forEach((checkbox) => {
            updateTaskTeamLeaderVisibility(checkbox.value, checkbox.checked);
            updateTaskTeamLeaderSelection(checkbox.value, checkbox.checked);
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

    const handleSelectAllSync = () => {
        syncVisibleCheckboxesToHidden();
        syncLeaderVisibilityFromVisibleCheckboxes();
    };

    const bulkSelectionToggler = createBulkSelectionToggler({
        checkboxSelector,
        checkboxAllSelector: '#js-check-all',
        wrapperElementSelector: assignedVolunteersContainerSelector,
        onCheckChange: updateCheckAllState,
        onCheckboxSelect: (event) => {
            const memberId = event.target.value;
            updateTaskTeamLeaderVisibility(memberId, true);
            updateTaskTeamLeaderSelection(memberId, true);
        },
        onCheckboxDeselect: (event) => {
            const memberId = event.target.value;
            updateTaskTeamLeaderVisibility(memberId, false);
            updateTaskTeamLeaderSelection(memberId, false);
        },
        onAllCheckboxesSelected: handleSelectAllSync,
        onAllCheckboxesDeselected: handleSelectAllSync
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

    const buildFullName = (row) => {
        const firstName = row.querySelector('[data-fieldname="first_name"]').textContent;
        const lastName = row.querySelector('[data-fieldname="last_name"]').textContent;

        return `${firstName} ${lastName}`;
    };

    const updateTaskTeamLeaderSelection = (memberId, checked) => {
        if (!taskTeamLeaderSelect) {
            return;
        }

        if (taskTeamLeaderSelect.value === memberId && !checked) {
            taskTeamLeaderSelect.value = '';
        }
    };

    const updateTaskTeamLeaderVisibility = (memberId, checked) => {
        if (!taskTeamLeaderSelect) {
            return;
        }

        [...taskTeamLeaderSelect.options].forEach((option) => {
            if (!option.value || option.value !== memberId) {
                return;
            }
            option.classList.toggle('hide', !checked);
        });
    };

    function addLeaderOption(memberId, fullName) {
        if (!taskTeamLeaderSelect) {
            return;
        }

        const existing = [...taskTeamLeaderSelect.options].find((option) => option.value === String(memberId));
        if (existing) {
            existing.classList.remove('hide');
            return;
        }

        const option = document.createElement('option');
        option.value = memberId;
        option.textContent = fullName;
        taskTeamLeaderSelect.appendChild(option);
    }
});
