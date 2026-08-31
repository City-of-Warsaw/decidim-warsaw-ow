import {createBulkSelectionToggler} from "src/decidim/bulk_selection_toggler";

$(() => {
    const memberListSelector = '.table-ow'
    const memberList = document.querySelector(memberListSelector);
    const massActionsButtonActive = document.getElementById('mass-actions-button-active');
    const massActionsTooltipWrapper = document.getElementById('mass-actions-tooltip-wrapper');
    const bulkAllActionsButton = document.getElementById('bulk-all-actions-button');
    const bulkAllActionsDropdown = document.getElementById('bulk-all-actions-dropdown');
    const bulkSendMessageForm = document.getElementById('bulk-send-message-form');

    if (bulkAllActionsButton) {
        bulkAllActionsButton.addEventListener('click', function () {
            bulkAllActionsDropdown.classList.toggle('hidden');
            const expanded = !bulkAllActionsDropdown.classList.contains('hidden');
            bulkAllActionsButton.setAttribute('aria-expanded', expanded.toString());
        });
    }

    document.addEventListener('click', function (event) {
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

    function updateBulkSendMessageFormSelection() {
        if (!bulkSendMessageForm) {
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

    // Action buttons dropdown functionality
    const actionButtons = document.querySelectorAll('[id^="actions-button-"]');

    actionButtons.forEach(button => {
        button.addEventListener("click", function (event) {
            event.preventDefault();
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
})
