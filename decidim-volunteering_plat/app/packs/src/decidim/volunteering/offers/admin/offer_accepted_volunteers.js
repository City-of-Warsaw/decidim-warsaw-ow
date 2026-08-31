import { createBulkSelectionToggler } from "src/decidim/bulk_selection_toggler";
import { initializeExportModal } from "../../utils/export_modal";
import { initializeMobileActionsDropdown } from "../../utils/mobile_actions_dropdown";
import { initializeSelectControlsButton } from "../../utils/select_controls_button";
import { initLinkClickGuard } from "src/decidim/volunteering/shared/link_click_guard";

initLinkClickGuard();

$(() => {
    const applicationListSelector = '.table-ow'
    const applicationListElement = document.querySelector(applicationListSelector);
    const massActionsButtonActive = document.getElementById('mass-actions-button-active');
    const massActionsTooltipWrapper = document.getElementById('mass-actions-tooltip-wrapper');
    const massActionsDropdown = document.getElementById('mass-actions-dropdown');
    const bulkAssignPositionForm = document.getElementById('bulk-assign-position-form');
    const bulkAssignTagForm = document.getElementById('bulk-assign-tag-form');
    const checkboxes = document.querySelectorAll(".js-check-all-accepted-volunteers");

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

    const bulkSendMessageForm = document.getElementById('bulk-send-message-form');

    const bulkSelectWorkCardsButton = document.getElementById('bulk-select-work-cards-button');
    const bulkOverwriteWorkCardsButton = document.getElementById('bulk-overwrite-work-cards-button');
    const bulkCreateWorkCardsButton = document.getElementById('bulk-create-work-cards-button');

    const bulkWorkCardsOverwrite = document.getElementById('bulk-work-cards-overwrite');
    const bulkWorkCardsOverwriteSubmitButton = bulkWorkCardsOverwrite.querySelector('button[type="submit"]');

    const bulkWorkCardsCreate = document.getElementById('bulk-work-cards-create');
    const bulkWorkCardsCreateSubmitButton = bulkWorkCardsCreate.querySelector('button[type="submit"]');
    const bulkWorkCardsCreateAndEdit = document.getElementById('bulk-work-cards-create-and-edit');
    const bulkWorkCardsCreateAndEditSubmitButton = bulkWorkCardsCreateAndEdit.querySelector('button[type="submit"]');

    const bulkWorkCardsCreateNoModal = document.getElementById('bulk-work-cards-create-no-modal');

    // Initialize export modal for accepted volunteers
    initializeExportModal({
        modalId: "export-accepted-volunteers-modal",
        triggerId: "export-accepted-volunteers-trigger",
        checkboxSelector: ".js-check-all-accepted-volunteers",
        allowFiltered: true,
        useDirectParams: true // Use direct params for accepted volunteers
    });

    initializeExportModal({
        modalId: "export-all-volunteers-modal",
        triggerId: "export-all-volunteers-trigger",
        allowFiltered: true,
        useDirectParams: true // Use direct params for accepted volunteers
    });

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

    if (bulkWorkCardsOverwrite) {
        bulkWorkCardsOverwrite.addEventListener("submit", (event) => {
            event.preventDefault();
            renderCheckboxIdsForBulkWorkCardsOverwrite();
            bulkWorkCardsOverwrite.submit();
            bulkWorkCardsOverwriteSubmitButton.disabled = true;
        });
    }

    if (bulkWorkCardsCreate) {
        bulkWorkCardsCreate.addEventListener("submit", (event) => {
            event.preventDefault();
            renderCheckboxIdsForBulkWorkCardsCreate();
            bulkWorkCardsCreate.submit();
            bulkWorkCardsCreateSubmitButton.disabled = true;
        });
    }

    if (bulkWorkCardsCreateAndEdit) {
        bulkWorkCardsCreateAndEdit.addEventListener("submit", (event) => {
            event.preventDefault();
            renderCheckboxIdsForBulkWorkCardsCreateAndEdit();
            bulkWorkCardsCreateAndEdit.submit();
            bulkWorkCardsCreateAndEditSubmitButton.disabled = true;
        });
    }

    if (bulkSelectWorkCardsButton) {
        bulkSelectWorkCardsButton.addEventListener("click", () => {
            const selectedIds = Array.from(checkboxes)
                .filter(cb => cb.checked)
                .map(cb => cb.value);

            const hasExistingWorkCard = selectedIds.some(id => {
                const workCardExists = document.getElementById(`work-card-exists-${id}`);
                return workCardExists && workCardExists.textContent === "true";
            });

            const hasOfferEvents = selectedIds.some(id => {
                const hasOfferEvents = document.getElementById(`has-offer-events-${id}`);
                return hasOfferEvents && hasOfferEvents.textContent === "true";
            });

            if (hasExistingWorkCard) {
                bulkOverwriteWorkCardsButton.click();
            } else {
                if (hasOfferEvents) {
                    renderCheckboxIdsForBulkWorkCardsCreateNoModal();
                    bulkWorkCardsCreateNoModal.submit();
                } else {
                    bulkCreateWorkCardsButton.click();
                }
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

    if (massActionsButtonActive) {
        massActionsButtonActive.addEventListener('click', function () {
            massActionsDropdown.classList.toggle('hidden');
        });
    }

    const bulkAllActionsButton = document.getElementById('bulk-all-actions-button');
    const bulkAllActionsDropdown = document.getElementById('bulk-all-actions-dropdown');

    if (bulkAllActionsButton) {
        bulkAllActionsButton.addEventListener('click', function () {
            bulkAllActionsDropdown.classList.toggle('hidden');
            const expanded = !bulkAllActionsDropdown.classList.contains('hidden');
            bulkAllActionsButton.setAttribute('aria-expanded', expanded.toString());
        });
    }

    const bulkAllAddWorkCardsButton = document.getElementById('bulk-all-add-work-cards-button');
    if (bulkAllAddWorkCardsButton) {
        bulkAllAddWorkCardsButton.addEventListener('click', function () {
            const anyWorkCardExists = bulkAllAddWorkCardsButton.dataset.anyWorkCardExists === 'true';
            bulkAllActionsDropdown.classList.add('hidden');
            if (anyWorkCardExists) {
                document.getElementById('bulk-all-overwrite-work-cards-trigger').click();
            } else {
                document.getElementById('bulk-all-create-work-cards-trigger').click();
            }
        });
    }

    document.addEventListener('click', function (event) {
        if (massActionsButtonActive && !massActionsButtonActive.contains(event.target) && !massActionsDropdown.contains(event.target)) {
            massActionsDropdown.classList.add('hidden');
        }
        if (bulkAllActionsButton && bulkAllActionsDropdown &&
            !bulkAllActionsButton.contains(event.target) && !bulkAllActionsDropdown.contains(event.target)) {
            bulkAllActionsDropdown.classList.add('hidden');
            bulkAllActionsButton.setAttribute('aria-expanded', 'false');
        }
    });

    if (bulkSendMessageForm) {
        bulkSendMessageForm.addEventListener("submit", (event) => {
            event.preventDefault();
            renderCheckboxIdsForBulkMessage();
            bulkSendMessageForm.submit();
        });
    }



    initializeMobileActionsDropdown({
        checkboxSelector: '.js-check-all-accepted-volunteers',
        exportTriggerId: 'export-accepted-volunteers-trigger',
        workCardsButtonId: 'bulk-select-work-cards-button'
    });

    initializeSelectControlsButton();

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

    const renderCheckboxIdsForBulkWorkCardsOverwrite = () => {
        const selectedIds = Array.from(checkboxes)
            .filter(cb => cb.checked)
            .map(cb => cb.value);

        selectedIds.forEach(id => {
            const input = document.createElement("input");
            input.type = "hidden";
            input.name = "ids[]";
            input.value = id;
            bulkWorkCardsOverwrite.appendChild(input);
        });
    }

    const renderCheckboxIdsForBulkWorkCardsCreate = () => {
        const selectedIds = Array.from(checkboxes)
            .filter(cb => cb.checked)
            .map(cb => cb.value);

        selectedIds.forEach(id => {
            const input = document.createElement("input");
            input.type = "hidden";
            input.name = "ids[]";
            input.value = id;
            bulkWorkCardsCreate.appendChild(input);
        });
    }

    const renderCheckboxIdsForBulkWorkCardsCreateAndEdit = () => {
        const selectedIds = Array.from(checkboxes)
            .filter(cb => cb.checked)
            .map(cb => cb.value);

        selectedIds.forEach(id => {
            const input = document.createElement("input");
            input.type = "hidden";
            input.name = "ids[]";
            input.value = id;
            bulkWorkCardsCreateAndEdit.appendChild(input);
        });
    }

    const renderCheckboxIdsForBulkWorkCardsCreateNoModal = () => {
        const selectedIds = Array.from(checkboxes)
            .filter(cb => cb.checked)
            .map(cb => cb.value);
            
        selectedIds.forEach(id => {
            const input = document.createElement("input");
            input.type = "hidden";
            input.name = "ids[]";
            input.value = id;
            bulkWorkCardsCreateNoModal.appendChild(input);
        });
    }

    const bulkSelectionToggler = createBulkSelectionToggler({
        checkboxSelector: '.js-check-all-accepted-volunteers',
        checkboxAllSelector: '#js-check-all',
        wrapperElementSelector: applicationListSelector,
        onCheckChange: () => {
            document.querySelectorAll('[data-dynamic-counter]').forEach(element => {
                element.innerText = bulkSelectionToggler.selectedCheckboxesCount();
            });
        },
        onCheckboxSelect: (event) => {
            const applicationId = $(event.target).val();
            synchronizeHiddenInput(applicationId, true);
            showMassActionButton();
        },
        onCheckboxDeselect: (event) => {
            const applicationId = $(event.target).val();
            synchronizeHiddenInput(applicationId, false);
        },
        onAllCheckboxesSelected: () => {
            if (applicationsCount()) {
                showMassActionButton();
            }
        },
        onAllCheckboxesDeselected: () => {
            hideMassActionButton();
        }
    })

    const applicationsCount = () => {
        return applicationListElement.querySelectorAll('tbody tr').length
    }
    const showMassActionButton = function () {
        if (massActionsTooltipWrapper) massActionsTooltipWrapper.classList.add('hidden')
        if (massActionsButtonActive) massActionsButtonActive.classList.remove('hidden')
    }

    const hideMassActionButton = function () {
        if (massActionsButtonActive) massActionsButtonActive.classList.add('hidden')
        if (massActionsTooltipWrapper) massActionsTooltipWrapper.classList.remove('hidden')
    }
    const synchronizeHiddenInput = (applicationId, checked) => {
        $(`.js-application-id-${applicationId}`).prop("checked", checked);
    }
});