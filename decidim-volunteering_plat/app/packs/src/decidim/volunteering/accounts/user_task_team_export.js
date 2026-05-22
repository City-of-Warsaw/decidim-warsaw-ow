// Simple export functionality for user task team members
function initializeUserTaskTeamExport() {
    const exportTrigger = document.getElementById('export-members-trigger');
    const exportModal = document.getElementById('export-members-modal');
    const exportCancel = document.getElementById('export-members-modal-cancel');
    const exportConfirm = document.getElementById('export-members-modal-confirm');
    const exportFormat = document.getElementById('export-members-modal-format');

    if (!exportTrigger || !exportModal || !exportConfirm) {
        return; // Elements not found, probably not on the right page
    }

    // Open modal
    exportTrigger.addEventListener("click", () => {
        exportModal.classList.remove("hidden");
    });

    // Close modal
    if (exportCancel) {
        exportCancel.addEventListener("click", () => {
            exportModal.classList.add("hidden");
        });
    }

    // Close modal when clicking outside
    exportModal.addEventListener("click", (event) => {
        if (event.target === exportModal) {
            exportModal.classList.add("hidden");
        }
    });

    // Export functionality
    exportConfirm.addEventListener("click", () => {
        const format = exportFormat.value;
        const exportUrl = exportConfirm.dataset.exportUrl;
        
        // Create form for export
        const exportForm = document.createElement("form");
        exportForm.method = "POST";
        exportForm.action = exportUrl;
        
        // Add CSRF token
        const csrfToken = document.querySelector('meta[name="csrf-token"]');
        if (csrfToken) {
            const csrfInput = document.createElement("input");
            csrfInput.type = "hidden";
            csrfInput.name = "authenticity_token";
            csrfInput.value = csrfToken.getAttribute("content");
            exportForm.appendChild(csrfInput);
        }
        
        // Add format
        const formatInput = document.createElement("input");
        formatInput.type = "hidden";
        formatInput.name = "format";
        formatInput.value = format;
        exportForm.appendChild(formatInput);
        
        document.body.appendChild(exportForm);
        exportForm.submit();
        document.body.removeChild(exportForm);
        
        exportModal.classList.add("hidden");
    });
}

// Initialize when DOM is ready
document.addEventListener('DOMContentLoaded', initializeUserTaskTeamExport);
