import {createBulkSelectionToggler} from "src/decidim/bulk_selection_toggler";
import {initializeExportModal} from "src/decidim/volunteering/utils/export_modal";

$(() => {
    const memberListSelector = '.table-ow'
    const memberList = document.querySelector(memberListSelector);
    const massActionsButton = document.getElementById('mass-actions-button');
    const massActionsButtonActive = document.getElementById('mass-actions-button-active');
    const massActionsTooltipWrapper = document.getElementById('mass-actions-tooltip-wrapper');
    const massActionsDropdown = document.getElementById('mass-actions-dropdown');

    createBulkSelectionToggler({
        checkboxSelector: '.js-check-all-members',
        checkboxAllSelector: '#js-check-all',
        wrapperElementSelector: memberListSelector,
        onCheckboxSelect: () => {
            updateMassActionsVisibility()
        },
        onCheckboxDeselect: () => {
            updateMassActionsVisibility()
        },
        onAllCheckboxesSelected: () => {
            updateMassActionsVisibility()
        },
        onAllCheckboxesDeselected: () => {
            updateMassActionsVisibility()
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

    // Mass actions dropdown functionality
    if (massActionsButtonActive) {
        massActionsButtonActive.addEventListener('click', function () {
            massActionsDropdown.classList.toggle('hidden');
        });
    }

    document.addEventListener('click', function (event) {
        if (massActionsButtonActive && !massActionsButtonActive.contains(event.target) && !massActionsDropdown.contains(event.target)) {
            massActionsDropdown.classList.add('hidden');
        }
    });

    // Add form validation on submit - Global function for sending messages
    window.sendMessageToSelected = function() {
        if (checkedMembersCount() === 0) {
            alert(window.I18n ? 
                I18n.t("decidim.admin.volunteering.offers.task_teams.no_members_selected") : 
                'Proszę wybrać co najmniej jednego członka zespołu zadaniowego.');
            return false;
        }
        
        const selectedIds = getSelectedMemberIds();
        const form = document.createElement('form');
        form.method = 'POST';
        form.action = window.location.pathname + '/send_message_to_selected';
        
        // Add CSRF token
        const csrfToken = document.querySelector('meta[name="csrf-token"]').getAttribute('content');
        const csrfInput = document.createElement('input');
        csrfInput.type = 'hidden';
        csrfInput.name = 'authenticity_token';
        csrfInput.value = csrfToken;
        form.appendChild(csrfInput);
        
        // Add selected member IDs with console logging for debugging
        console.log('Selected member IDs:', selectedIds);
        selectedIds.forEach(id => {
            console.log('Adding member_ids[]:', id);
            const input = document.createElement('input');
            input.type = 'hidden';
            input.name = 'member_ids[]';
            input.value = id;
            form.appendChild(input);
        });
        
        document.body.appendChild(form);
        console.log('Form action:', form.action);
        console.log('Form data:', new FormData(form));
        form.submit();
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
    
    // Initialize export modal
    initializeExportModal({
        modalId: 'export-members-modal',
        triggerId: 'export-members-trigger',
        checkboxSelector: '.js-check-all-members',
        allowFiltered: false
    });
})
