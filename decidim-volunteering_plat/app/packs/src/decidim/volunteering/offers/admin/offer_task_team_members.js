import {createBulkSelectionToggler} from "src/decidim/bulk_selection_toggler";
import {initializeExportModal} from "src/decidim/volunteering/utils/export_modal";
import {initializeMobileActionsDropdown} from "src/decidim/volunteering/utils/mobile_actions_dropdown";

$(() => {
    const memberListSelector = '.table-ow'
    const memberList = document.querySelector(memberListSelector);
    const massActionsButtonActive = document.getElementById('mass-actions-button-active');
    const massActionsTooltipWrapper = document.getElementById('mass-actions-tooltip-wrapper');
    const massActionsDropdown = document.getElementById('mass-actions-dropdown');
    const bulkAllActionsButton = document.getElementById('bulk-all-actions-button');
    const bulkAllActionsDropdown = document.getElementById('bulk-all-actions-dropdown');
    const bulkSendMessageForm = document.getElementById('bulk-send-message-form');

    initializeMobileActionsDropdown({
        checkboxSelector: '.js-check-all-members',
        exportTriggerId: 'export-selected-members-trigger'
    });

    if (bulkAllActionsButton) {
        bulkAllActionsButton.addEventListener('click', function () {
            bulkAllActionsDropdown.classList.toggle('hidden');
            const expanded = !bulkAllActionsDropdown.classList.contains('hidden');
            bulkAllActionsButton.setAttribute('aria-expanded', expanded.toString());
        });
    }

    document.addEventListener('click', function (event) {
        if (massActionsButtonActive && massActionsDropdown &&
          !massActionsButtonActive.contains(event.target) && !massActionsDropdown.contains(event.target)) {
            massActionsDropdown.classList.add('hidden');
        }
        if (bulkAllActionsButton && bulkAllActionsDropdown &&
          !bulkAllActionsButton.contains(event.target) && !bulkAllActionsDropdown.contains(event.target)) {
            bulkAllActionsDropdown.classList.add('hidden');
            bulkAllActionsButton.setAttribute('aria-expanded', 'false');
        }
    });

    createBulkSelectionToggler({
        checkboxSelector: '.js-check-all-members',
        checkboxAllSelector: '#js-check-all',
        wrapperElementSelector: memberListSelector,
        onCheckboxSelect: () => {
            updateMassActionsVisibility()
            updateBulkSendMessageFormSelection()
        },
        onCheckboxDeselect: () => {
            updateMassActionsVisibility()
            updateBulkSendMessageFormSelection()
        },
        onAllCheckboxesSelected: () => {
            updateMassActionsVisibility()
            updateBulkSendMessageFormSelection()
        },
        onAllCheckboxesDeselected: () => {
            updateMassActionsVisibility()
            updateBulkSendMessageFormSelection()
        }
    });

    const checkedMembersCount = () => {
        if (!memberList) {
            return 0;
        }

        return memberList.querySelectorAll('tbody input[type="checkbox"]:checked').length
    }

    const updateMassActionsVisibility = () => {
        const count = checkedMembersCount();
        if (count > 0) {
            showMassActions()
        } else {
            hideMassActions()
        }
    }

    const showMassActions = () => {
        if (massActionsTooltipWrapper) massActionsTooltipWrapper.classList.add('hidden')
        if (massActionsButtonActive) massActionsButtonActive.classList.remove('hidden')
    }

    const hideMassActions = () => {
        if (massActionsButtonActive) massActionsButtonActive.classList.add('hidden')
        if (massActionsTooltipWrapper) massActionsTooltipWrapper.classList.remove('hidden')
    }

    if (massActionsButtonActive) {
        massActionsButtonActive.addEventListener('click', function () {
            massActionsDropdown.classList.toggle('hidden');
        });
    }

    function updateBulkSendMessageFormSelection() {
        if (!bulkSendMessageForm || !memberList) {
            return;
        }

        const selectedIds = getSelectedMemberIds();
        const inputs = [...bulkSendMessageForm.querySelectorAll('.js-check-hidden-member')];
        inputs.forEach((input) => input.checked = selectedIds.includes(input.value))
    }

    const getSelectedMemberIds = () => {
        const checkboxes = memberList.querySelectorAll('.js-check-all-members:checked');
        return Array.from(checkboxes).map(cb => cb.value);
    }

    initializeExportModal({
        modalId: 'export-selected-members-modal',
        triggerId: 'export-selected-members-trigger',
        checkboxSelector: '.js-check-all-members',
        allowFiltered: false
    });

    // Use a non-matching selector so this modal always exports the full team.
    initializeExportModal({
        modalId: 'export-all-members-modal',
        triggerId: 'export-all-members-trigger',
        checkboxSelector: '.js-export-all-no-selection',
        allowFiltered: false
    });
})
