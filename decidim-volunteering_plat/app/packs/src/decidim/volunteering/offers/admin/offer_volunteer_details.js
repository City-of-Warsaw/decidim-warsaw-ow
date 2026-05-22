$(() => {
    console.log("offer_volunteer_details");
    
    // Initialize volunteer export modal
    const exportTrigger = document.getElementById("export-volunteer-trigger");
    const exportModal = document.getElementById("export-volunteer-modal");
    const exportCancel = document.getElementById("export-volunteer-modal-cancel");
    const exportConfirm = document.getElementById("export-volunteer-modal-confirm");
    const exportFormat = document.getElementById("export-volunteer-modal-format");

    if (exportTrigger && exportModal) {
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
        if (exportConfirm) {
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
                
                // Submit form
                document.body.appendChild(exportForm);
                exportForm.submit();
                document.body.removeChild(exportForm);
                
                // Close modal
                exportModal.classList.add("hidden");
            });
        }
    }

    const volunteerDetailsButton = document.getElementById("volunteer-details");
    const recruitmentFormButton = document.getElementById("recruitment-form");
    const volunteerNoteButton = document.getElementById("volunteer-note");

    const volunteerDataTab = document.getElementById("volunteer-data-tab");
    const recruitmentFormTab = document.getElementById("recruitment-form-tab");
    const volunteerNoteTab = document.getElementById("volunteer-note-tab");

    const editVolunteerNoteButton = document.getElementById("edit-volunteer-note");
    const volunteerNoteForm = document.getElementById("volunteer-note-form");
    const volunteerNoteContent = document.getElementById("volunteer-note-content");

    const editVolunteerDataButton = document.getElementById("edit-volunteer-data-button");
    const volunteerDataTable = document.getElementById("volunteer-data-table");
    const volunteerDataForm = document.getElementById("volunteer-data-form");

    volunteerDetailsButton.addEventListener("click", () => {
        volunteerDetailsButton.classList.add("border-b-2", "border-primary-800");
        if (recruitmentFormButton) {
            recruitmentFormButton.classList.remove("border-b-2", "border-primary-800");
        }
        volunteerNoteButton.classList.remove("border-b-2", "border-primary-800");

        volunteerDataTab.classList.remove("hidden");
        if (recruitmentFormTab) {
            recruitmentFormTab.classList.add("hidden");
        }
        volunteerNoteTab.classList.add("hidden");
    });

    if (recruitmentFormButton) {
        recruitmentFormButton.addEventListener("click", () => {
            volunteerDetailsButton.classList.remove("border-b-2", "border-primary-800");
            recruitmentFormButton.classList.add("border-b-2", "border-primary-800");
            volunteerNoteButton.classList.remove("border-b-2", "border-primary-800");

            volunteerDataTab.classList.add("hidden");
            recruitmentFormTab.classList.remove("hidden");
            volunteerNoteTab.classList.add("hidden");
        });
    }

    volunteerNoteButton.addEventListener("click", () => {
        volunteerDetailsButton.classList.remove("border-b-2", "border-primary-800");
        if (recruitmentFormButton) {
            recruitmentFormButton.classList.remove("border-b-2", "border-primary-800");
        }
        volunteerNoteButton.classList.add("border-b-2", "border-primary-800");

        volunteerDataTab.classList.add("hidden");
        if (recruitmentFormTab) {
            recruitmentFormTab.classList.add("hidden");
        }
        volunteerNoteTab.classList.remove("hidden");
    });

    editVolunteerNoteButton.addEventListener("click", () => {
        volunteerNoteForm.classList.remove("hidden");
        volunteerNoteContent.classList.add("hidden");
        editVolunteerNoteButton.style.display = "none";
    });

    editVolunteerDataButton.addEventListener("click", () => {
        volunteerDataTable.classList.add("hidden");
        volunteerDataForm.classList.remove("hidden");
        editVolunteerDataButton.style.display = "none";
    });
});