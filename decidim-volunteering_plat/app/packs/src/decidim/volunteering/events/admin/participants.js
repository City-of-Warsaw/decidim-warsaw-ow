import {createBulkSelectionToggler} from "src/decidim/bulk_selection_toggler";
import { initializeExportModal } from "../../utils/export_modal";

const sendMessageButton = document.getElementById('send-message-to-selected');

const participantsListSelector = '.table-list'
const participantsListElement = document.querySelector(participantsListSelector);

// Initialize export modal for participants
initializeExportModal({
    modalId: "export-participants-modal",
    triggerId: "export-participants-trigger",
    checkboxSelector: ".js-check-all-participants",
    allowFiltered: false
});

if (sendMessageButton) {
    sendMessageButton.addEventListener('click', function () {
        const selectedParticipants = getSelectedParticipants();
        if (selectedParticipants.length === 0) {
            alert('Nie wybrano żadnych uczestników.');
            return;
        }
        
        // Set selected participant IDs in the hidden form
        document.getElementById('selected_participant_ids').value = selectedParticipants.join(',');
        
        // Submit the form
        document.getElementById('send_message_form').submit();
    });
}

createBulkSelectionToggler({
    checkboxSelector: '.js-check-all-participants',
    checkboxAllSelector: '#js-check-all',
    wrapperElementSelector: participantsListSelector,
    onCheckboxSelect: (event) => {
        const participantId = $(event.target).val();
        synchronizeHiddenInput(participantId, true);
        enableSendMessageButton();
    },
    onCheckboxDeselect: (event) => {
        const participantId = $(event.target).val();
        synchronizeHiddenInput(participantId, false);
    },
    onAllCheckboxesSelected: () => {
        if (participantsCount()) {
            enableSendMessageButton();
        }
    },
    onAllCheckboxesDeselected: () => {
        disableSendMessageButton();
    }
})

const getSelectedParticipants = () => {
    const selectedCheckboxes = document.querySelectorAll('.js-check-all-participants:checked');
    return Array.from(selectedCheckboxes).map(checkbox => checkbox.value);
}

const participantsCount = () => {
    return participantsListElement.querySelectorAll('tbody tr').length
}
const enableSendMessageButton = function () {
    sendMessageButton.disabled = false;
    toggleSendMessageTooltip(false);
}

const disableSendMessageButton = function () {
    sendMessageButton.disabled = true;
    toggleSendMessageTooltip(true);
}
const synchronizeHiddenInput = (participantId, checked) => {
    $(`.js-participant-id-${participantId}`).prop("checked", checked);
}

const toggleSendMessageTooltip = (enabled) => {
    const tooltipId = sendMessageButton.parentElement.getAttribute('aria-describedby');
    const tooltip = document.getElementById(tooltipId);
    if (tooltip) {
        tooltip.classList.toggle('!hidden', !enabled);
    }
}