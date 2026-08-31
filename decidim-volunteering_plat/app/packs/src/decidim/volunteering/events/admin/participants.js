import { createBulkSelectionToggler } from "src/decidim/bulk_selection_toggler";
import { initializeExportModal } from "../../utils/export_modal";

$(() => {
    const participantsListSelector = '.table-list';
    const participantsListElement = document.querySelector(participantsListSelector);
    const massActionsButtonActive = document.getElementById('mass-actions-button-active');
    const massActionsTooltipWrapper = document.getElementById('mass-actions-tooltip-wrapper');
    const massActionsDropdown = document.getElementById('mass-actions-dropdown');
    const bulkAllActionsButton = document.getElementById('bulk-all-actions-button');
    const bulkAllActionsDropdown = document.getElementById('bulk-all-actions-dropdown');
    const bulkSendMessageForm = document.getElementById('bulk-send-message-form');
    const checkboxes = document.querySelectorAll('.js-check-all-participants');

    initializeExportModal({
        modalId: "export-participants-modal",
        triggerId: "export-participants-trigger",
        checkboxSelector: ".js-check-all-participants",
        allowFiltered: false
    });

    initializeExportModal({
        modalId: "export-all-participants-modal",
        triggerId: "bulk-all-export-trigger",
        allowFiltered: false
    });

    if (massActionsButtonActive) {
        massActionsButtonActive.addEventListener('click', () => {
            massActionsDropdown.classList.toggle('hidden');
        });
    }

    if (bulkAllActionsButton) {
        bulkAllActionsButton.addEventListener('click', () => {
            bulkAllActionsDropdown.classList.toggle('hidden');
            const expanded = !bulkAllActionsDropdown.classList.contains('hidden');
            bulkAllActionsButton.setAttribute('aria-expanded', expanded.toString());
        });
    }

    document.addEventListener('click', (event) => {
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

    if (bulkSendMessageForm) {
        bulkSendMessageForm.addEventListener('submit', (event) => {
            event.preventDefault();

            const selectedIds = Array.from(checkboxes)
                .filter(cb => cb.checked)
                .map(cb => cb.value);

            if (selectedIds.length === 0) {
                return;
            }

            let participantIdsInput = bulkSendMessageForm.querySelector('input[name="participant_ids"]');
            if (!participantIdsInput) {
                participantIdsInput = document.createElement('input');
                participantIdsInput.type = 'hidden';
                participantIdsInput.name = 'participant_ids';
                bulkSendMessageForm.appendChild(participantIdsInput);
            }

            participantIdsInput.value = selectedIds.join(',');
            bulkSendMessageForm.submit();
        });
    }

    const bulkSelectionToggler = createBulkSelectionToggler({
        checkboxSelector: '.js-check-all-participants',
        checkboxAllSelector: '#js-check-all',
        wrapperElementSelector: participantsListSelector,
        onCheckChange: () => {
            document.querySelectorAll('[data-dynamic-counter]').forEach(element => {
                element.innerText = bulkSelectionToggler.selectedCheckboxesCount();
            });
        },
        onCheckboxSelect: () => {
            showMassActionButton();
        },
        onCheckboxDeselect: () => {},
        onAllCheckboxesSelected: () => {
            if (participantsCount()) {
                showMassActionButton();
            }
        },
        onAllCheckboxesDeselected: () => {
            hideMassActionButton();
        }
    });

    const participantsCount = () => {
        return participantsListElement.querySelectorAll('tbody tr').length;
    };

    const showMassActionButton = () => {
        if (massActionsTooltipWrapper) massActionsTooltipWrapper.classList.add('hidden');
        if (massActionsButtonActive) massActionsButtonActive.classList.remove('hidden');
    };

    const hideMassActionButton = () => {
        if (massActionsButtonActive) massActionsButtonActive.classList.add('hidden');
        if (massActionsTooltipWrapper) massActionsTooltipWrapper.classList.remove('hidden');
    };
});
