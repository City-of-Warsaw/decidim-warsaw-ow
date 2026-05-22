import {createBulkSelectionToggler} from "src/decidim/bulk_selection_toggler";
import {initializeExportModal} from "src/decidim/volunteering/utils/export_modal";

// Declare variables at module level so they're accessible in both DOMContentLoaded and $(() => {})
let massActionsButton;
let massActionsButtonActive;
let massActionsTooltipWrapper;
let massActionsDropdown;

document.addEventListener('DOMContentLoaded', function () {
    const toggleFiltersButton = document.getElementById("filters-toggle-button")
    const filtersSection = document.getElementById("filters-section")

    massActionsButton = document.getElementById('mass-actions-button');
    massActionsButtonActive = document.getElementById('mass-actions-button-active');
    massActionsTooltipWrapper = document.getElementById('mass-actions-tooltip-wrapper');
    massActionsDropdown = document.getElementById('mass-actions-dropdown');

    const statusesButton = document.getElementById('status-filter-button');
    const statusesDropdown = document.getElementById('status-filter-dropdown');

    const positionsButton = document.getElementById('position-filter-button');
    const positionsDropdown = document.getElementById('position-filter-dropdown');

    const tagsButton = document.getElementById('tags-filter-button');
    const tagsDropdown = document.getElementById('tags-filter-dropdown');

    const bulkStatusForm = document.getElementById("bulk-status-form");
    const bulkSendMessageForm = document.getElementById("bulk-send-message-form");
    const checkboxes = document.querySelectorAll(".js-check-all-file");

    const bulkAcceptButton = document.getElementById("bulk-accept-button");
    const bulkRejectButton = document.getElementById("bulk-reject-button");
    const bulkInRecruitmentButton = document.getElementById("bulk-in-recruitment-button");
    const bulkAwaitingButton = document.getElementById("bulk-awaiting-button");
    const bulkResignButton = document.getElementById("bulk-resign-button");

    //positions and tags
    const bulkAssignPositionForm = document.getElementById('bulk-assign-position-form');
    const bulkAssignTagForm = document.getElementById('bulk-assign-tag-form');

    const addTagSelect = document.getElementById('bulk-assign-tag-select');
    const addPositionSelect = document.getElementById('bulk-assign-position-select');
    const deleteTagSelect = document.getElementById('bulk-delete-tag-select');
    const deletePositionSelect = document.getElementById('bulk-delete-position-select');

    const bulkAssignPositionButton = document.getElementById('bulk-assign-position-button');
    const bulkAssignTagButton = document.getElementById('bulk-assign-tag-button');

    const bulkDeleteTagButton = document.getElementById('bulk-delete-tag-button');
    const bulkDeletePositionButton = document.getElementById('bulk-delete-position-button');

    const bulkDeleteTagForm = document.getElementById('bulk-delete-tag-form');
    const bulkDeletePositionForm = document.getElementById('bulk-delete-position-form');

    
    if (addTagSelect) {
        addTagSelect.addEventListener("change", () => {
            const selectedTag = addTagSelect.value;
            if (selectedTag) {
                bulkAssignTagButton.disabled = false;
            } else {
                bulkAssignTagButton.disabled = true;
            }
        });
    }

    if (addPositionSelect) {
        addPositionSelect.addEventListener("change", () => {
            const selectedPosition = addPositionSelect.value;
            if (selectedPosition) {
                bulkAssignPositionButton.disabled = false;
            } else {
                bulkAssignPositionButton.disabled = true;
            }
        });
    }

    if (deleteTagSelect) {
        deleteTagSelect.addEventListener("change", () => {
            const selectedTag = deleteTagSelect.value;
            if (selectedTag) {
                bulkDeleteTagButton.disabled = false;
            } else {
                bulkDeleteTagButton.disabled = true;
            }
        });
    }


    if (deletePositionSelect) {
        deletePositionSelect.addEventListener("change", () => {
            const selectedPosition = deletePositionSelect.value;
            if (selectedPosition) {
                bulkDeletePositionButton.disabled = false;
            } else {
                bulkDeletePositionButton.disabled = true;
            }
        });
    }

    if (bulkDeleteTagButton) {
        bulkDeleteTagButton.addEventListener("click", () => {
            renderCheckboxIdsForBulkDeleteTag();
            bulkDeleteTagForm.submit();
        });
    }

    if (bulkDeletePositionButton) {
        bulkDeletePositionButton.addEventListener("click", () => {
            renderCheckboxIdsForBulkDeletePosition();
            bulkDeletePositionForm.submit();
        });
    }


    if (bulkAssignPositionButton) {
        bulkAssignPositionButton.addEventListener("click", () => {
            renderCheckboxIdsForBulkAssignPosition();
            bulkAssignPositionForm.submit();
        });
    }

    if (bulkAssignTagButton) {
        bulkAssignTagButton.addEventListener("click", () => {
            renderCheckboxIdsForBulkAssignTag();
            bulkAssignTagForm.submit();
        });
    }

    if (bulkAcceptButton){
        bulkAcceptButton.addEventListener("click", () => {
            renderCheckboxIdsForBulk();
            document.getElementById("application_status").value = 'accepted';
            bulkStatusForm.submit();
        });
    }

    if (bulkRejectButton){
        bulkRejectButton.addEventListener("click", () => {
            renderCheckboxIdsForBulk();
            document.getElementById("application_status").value = 'rejected';
            bulkStatusForm.submit();
        });
    }

    if (bulkInRecruitmentButton){
        bulkInRecruitmentButton.addEventListener("click", () => {
            renderCheckboxIdsForBulk();
            document.getElementById("application_status").value = 'in_recruitment';
            bulkStatusForm.submit();
        });
    }

    if (bulkAwaitingButton){
        bulkAwaitingButton.addEventListener("click", () => {
            renderCheckboxIdsForBulk();
            document.getElementById("application_status").value = 'awaiting';
            bulkStatusForm.submit();
        });
    }

    if (bulkResignButton){
        bulkResignButton.addEventListener("click", () => {
            renderCheckboxIdsForBulk();
            document.getElementById("application_status").value = 'resignation';
            bulkStatusForm.submit();
        });
    }

    // Handle bulk send message form submission
    if (bulkSendMessageForm) {
        bulkSendMessageForm.addEventListener("submit", (event) => {
            event.preventDefault();
            renderCheckboxIdsForBulkMessage();
            bulkSendMessageForm.submit();
        });
    }

    // Export functionality - using universal component
    initializeExportModal({
        modalId: 'export-modal',
        triggerId: 'export-data-trigger',
        checkboxSelector: '.js-check-all-file',
        allowFiltered: true
    });

    if (toggleFiltersButton){
        toggleFiltersButton.addEventListener('click', function () {
            filtersSection.classList.toggle('hidden');
        });
    }

    if (massActionsButtonActive){
        massActionsButtonActive.addEventListener('click', function () {
            massActionsDropdown.classList.toggle('hidden');
        });
    }

    if (statusesButton){
        statusesButton.addEventListener('click', function () {
            statusesDropdown.classList.toggle('hidden');
        });
    }

    if (positionsButton){
        positionsButton.addEventListener('click', function () {
            positionsDropdown.classList.toggle('hidden');
        });
    }

    if (tagsButton) {
        tagsButton.addEventListener('click', function () {
            tagsDropdown.classList.toggle('hidden');
        });
    }
    
    //action buttons

    const actionButtons = document.querySelectorAll('[id^="actions-button-"]');

    actionButtons.forEach(button => {
        button.addEventListener("click", function (event) {
            const id = button.id.replace("actions-button-", "");
            const dropdown = document.getElementById(`actions-dropdown-${id}`);
            if (dropdown) {
                dropdown.classList.toggle("hidden");
            }

            dropdown.addEventListener('click', function (event){
                dropdown.classList.add('hidden');
            })

            document.addEventListener('click', function (event) {
                if (!button.contains(event.target) && !dropdown.contains(event.target)) {
                    dropdown.classList.add('hidden');
                }
            });
        });
    });

    document.addEventListener('click', function (event) {
        if (statusesButton && !statusesButton.contains(event.target) && !statusesDropdown.contains(event.target)) {
            statusesDropdown.classList.add('hidden');
        }
        if (positionsButton && !positionsButton.contains(event.target) && !positionsDropdown.contains(event.target)) {
            positionsDropdown.classList.add('hidden');
        }
        if (tagsButton && !tagsButton.contains(event.target) && !tagsDropdown.contains(event.target)) {
            tagsDropdown.classList.add('hidden');
        }
        if (massActionsButtonActive && !massActionsButtonActive.contains(event.target)) {
            massActionsDropdown.classList.add('hidden');
        }
    });

    const renderCheckboxIdsForBulkDeletePosition = () => {
        const selectedIds = Array.from(checkboxes)
            .filter(cb => cb.checked)
            .map(cb => cb.value);

        selectedIds.forEach(id => {
            const input = document.createElement("input");
            input.type = "hidden";
            input.name = "ids[]";
            input.value = id;
            bulkDeletePositionForm.appendChild(input);
        });
    }

    const renderCheckboxIdsForBulkDeleteTag = () => {
        const selectedIds = Array.from(checkboxes)
            .filter(cb => cb.checked)
            .map(cb => cb.value);

        selectedIds.forEach(id => {
            const input = document.createElement("input");
            input.type = "hidden";
            input.name = "ids[]";
            input.value = id;
            bulkDeleteTagForm.appendChild(input);
        });
    }

    const renderCheckboxIdsForBulkAssignPosition = () => {
        const selectedIds = Array.from(checkboxes)
            .filter(cb => cb.checked)
            .map(cb => cb.value);

        selectedIds.forEach(id => {
            const input = document.createElement("input");
            input.type = "hidden";
            input.name = "ids[]";
            input.value = id;
            bulkAssignPositionForm.appendChild(input);
        });
    }

    const renderCheckboxIdsForBulkAssignTag = () => {
        const selectedIds = Array.from(checkboxes)
            .filter(cb => cb.checked)
            .map(cb => cb.value);

        selectedIds.forEach(id => {
            const input = document.createElement("input");
            input.type = "hidden";
            input.name = "ids[]";
            input.value = id;
            bulkAssignTagForm.appendChild(input);
        });
    }

    const renderCheckboxIdsForBulk = () => {
        const selectedIds = Array.from(checkboxes)
            .filter(cb => cb.checked)
            .map(cb => cb.value);

        selectedIds.forEach(id => {
            const input = document.createElement("input");
            input.type = "hidden";
            input.name = "ids[]";
            input.value = id;
            bulkStatusForm.appendChild(input);
        });
    }

    const renderCheckboxIdsForBulkMessage = () => {
        const selectedIds = Array.from(checkboxes)
            .filter(cb => cb.checked)
            .map(cb => cb.value);

        selectedIds.forEach(id => {
            const input = document.createElement("input");
            input.type = "hidden";
            input.name = "ids[]";
            input.value = id;
            bulkSendMessageForm.appendChild(input);
        });
    }
});

$(() => {

    const applicationListSelector = '.table-ow'
    const applicationListElement = document.querySelector(applicationListSelector);

    const getButtonElements = () => {
        return {
            bulkAcceptButton: document.getElementById('bulk-accept-button'),
            bulkRejectButton: document.getElementById('bulk-reject-button'),
            bulkInRecruitmentButton: document.getElementById('bulk-in-recruitment-button'),
            bulkAwaitingButton: document.getElementById('bulk-awaiting-button'),
            bulkAddTagsButton: document.getElementById('bulk-add-tags-button'),
            bulkDeleteTagsButton: document.getElementById('bulk-delete-tags-button'),
            bulkAddPositionsButton: document.getElementById('bulk-add-positions-button'),
            bulkDeletePositionsButton: document.getElementById('bulk-delete-positions-button')
        };
    };

    // Get statuses of all currently selected checkboxes
    const getSelectedStatuses = () => {
        const selectedCheckboxes = document.querySelectorAll('.js-check-all-file:checked');
        const statuses = new Set();
        selectedCheckboxes.forEach(checkbox => {
            const status = $(checkbox).data('status');
            if (status) {
                statuses.add(status);
            }
        });
        return Array.from(statuses);
    };

    // Update button visibility based on selected statuses
    const updateButtonVisibility = () => {
        const statuses = getSelectedStatuses();
        const buttons = getButtonElements();

        // If there are no selected statuses, hide all action buttons.
        if (statuses.length === 0) {
            Object.values(buttons).forEach(btn => btn && btn.classList.add('hidden'));
            const noStatusChangeSpan = document.getElementById('no-status-change');
            if (noStatusChangeSpan) noStatusChangeSpan.classList.remove('hidden');
            return;
        }

        // Statuses required for tag and position actions
        const allIn = arr => statuses.length > 0 && statuses.every(s => arr.includes(s));

        // Always determine allowed status-change actions (narrowest intersection of allowed on ALL statuses)
        const statusToActions = {
            awaiting: [
                'bulkAcceptButton',
                'bulkRejectButton',
                'bulkInRecruitmentButton',
            ],
            in_recruitment: [
                'bulkAcceptButton',
                'bulkRejectButton',
            ],
            accepted: [
                'bulkAwaitingButton',
            ],
            rejected: [
                'bulkAwaitingButton'
            ]
        };

        // Collect possible status change action keys for all selected statuses and take intersection
        const actionsPerStatus = statuses.map(status => statusToActions[status] || []);
        const intersection = (arrays) => {
            if (arrays.length === 0) return [];
            return arrays.reduce((a, b) => a.filter(c => b.includes(c)));
        };
        const allowedActions = intersection(actionsPerStatus);

        // Custom handling for bulk tags (only for "in_recruitment")
        const showTags = allIn(['awaiting', 'in_recruitment', 'accepted']);
        // Custom handling for bulk positions (for "awaiting" and/or "in_recruitment" and no other statuses)
        const allowedPositionsStatuses = ['awaiting', 'in_recruitment', 'accepted'];
        const showPositions = allIn(allowedPositionsStatuses);

        // Show/hide buttons
        Object.entries(buttons).forEach(([key, btn]) => {
            if (!btn) return;

            if (['bulkAddTagsButton', 'bulkDeleteTagsButton'].includes(key)) {
                if (showTags) {
                    btn.classList.remove('hidden');
                } else {
                    btn.classList.add('hidden');
                }
            } else if (['bulkAddPositionsButton', 'bulkDeletePositionsButton'].includes(key)) {
                if (showPositions) {
                    btn.classList.remove('hidden');
                } else {
                    btn.classList.add('hidden');
                }
            } else {
                if (allowedActions.includes(key)) {
                    btn.classList.remove('hidden');
                } else {
                    btn.classList.add('hidden');
                }
            }
        });

        // "no status change" message should show if no status-change actions are available
        const noStatusChangeSpan = document.getElementById('no-status-change');

        if (noStatusChangeSpan) {
            const statusChangeButtonIds = [
                'bulk-accept-button',
                'bulk-reject-button',
                'bulk-in-recruitment-button',
                'bulk-awaiting-button'
            ];
            // Check if at least one is visible
            const anyVisible = statusChangeButtonIds.some(id => {
                const btn = document.getElementById(id);
                return btn && !btn.classList.contains('hidden');
            });
            if (anyVisible) {
                noStatusChangeSpan.classList.add('hidden');
            } else {
                noStatusChangeSpan.classList.remove('hidden');
            }
        }
    };

    createBulkSelectionToggler({
        checkboxSelector: '.js-check-all-file',
        checkboxAllSelector: '#js-check-all',
        wrapperElementSelector: applicationListSelector,
        onCheckboxSelect: (event) => {
            const applicationId = $(event.target).val();
            synchronizeHiddenInput(applicationId, true);
            showMassActionButton();
            updateButtonVisibility();
        },
        onCheckboxDeselect: (event) => {
            const applicationId = $(event.target).val();
            synchronizeHiddenInput(applicationId, false);
            updateButtonVisibility();
        },
        onAllCheckboxesSelected: () => {
            if (applicationsCount()) {
                showMassActionButton();
            }
            updateButtonVisibility();
        },
        onAllCheckboxesDeselected: () => {
            hideMassActionButton();
            updateButtonVisibility();
        }
    });

    // Initialize button visibility on page load
    updateButtonVisibility();

    const applicationsCount = () => {
        return applicationListElement.querySelectorAll('tbody tr').length
    }
    const showMassActionButton = function() {
        if (massActionsTooltipWrapper) massActionsTooltipWrapper.classList.add('hidden')
        if (massActionsButtonActive) massActionsButtonActive.classList.remove('hidden')
    }

    const hideMassActionButton = function() {
        if (massActionsButtonActive) massActionsButtonActive.classList.add('hidden')
        if (massActionsTooltipWrapper) massActionsTooltipWrapper.classList.remove('hidden')
    }
    const synchronizeHiddenInput = (applicationId, checked) => {
        $(`.js-accepted_volunteer-id-${applicationId}`).prop("checked", checked);
    }
});
