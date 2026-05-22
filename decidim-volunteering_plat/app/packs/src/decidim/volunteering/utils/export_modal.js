// Universal export functionality
export function initializeExportModal(options = {}) {
    const {
        modalId,
        triggerId,
        checkboxSelector = '.js-check-all-members',
        allowFiltered = false,
        useDirectParams = false // parameter for direct params vs filter[...] params
    } = options;

    const exportTrigger = document.getElementById(triggerId);
    const exportModal = document.getElementById(modalId);
    const exportCancel = document.getElementById(`${modalId}-cancel`);
    const exportConfirm = document.getElementById(`${modalId}-confirm`);
    const exportSelectionType = document.getElementById(`${modalId}-selection-type`);
    const exportFormat = document.getElementById(`${modalId}-format`);

    if (!exportTrigger || !exportModal || !exportConfirm || !exportSelectionType || !exportFormat) {
        console.warn('Export modal elements not found');
        return;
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
        const selectionType = exportSelectionType.value;
        const format = exportFormat.value;
        const exportUrl = exportConfirm.dataset.exportUrl;
        const modalIdFromDataset = exportConfirm.dataset.modalId;
        
        let selectedIds = [];
        if (selectionType === "selected") {
            const checkboxes = document.querySelectorAll(checkboxSelector);
            selectedIds = Array.from(checkboxes)
                .filter(cb => cb.checked)
                .map(cb => cb.value);
                
            if (selectedIds.length === 0) {
                alert(window.I18n ? 
                    I18n.t("decidim.volunteering.admin.export.no_items_selected") : 
                    'Proszę wybrać co najmniej jeden element do eksportu.');
                return;
            }
        }
        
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
        
        // Add selection type
        const selectionInput = document.createElement("input");
        selectionInput.type = "hidden";
        selectionInput.name = "export_type";
        selectionInput.value = selectionType;
        exportForm.appendChild(selectionInput);
        
        // Add format
        const formatInput = document.createElement("input");
        formatInput.type = "hidden";
        formatInput.name = "format";
        formatInput.value = format;
        exportForm.appendChild(formatInput);
        
        // Add selected IDs if needed
        if (selectionType === "selected") {
            selectedIds.forEach(id => {
                const idInput = document.createElement("input");
                idInput.type = "hidden";
                idInput.name = "selected_ids[]";
                idInput.value = id;
                exportForm.appendChild(idInput);
            });
        }
        
        // Add current filter parameters for filtered export (if supported)
        if (selectionType === "filtered" && allowFiltered) {
            const currentUrl = new URL(window.location);
            
            if (useDirectParams) {
                // For accepted volunteers - direct params
                // Support both scalar and array params in URL (offer_position and offer_position[])
                let filterPositions = [];
                const posArray = currentUrl.searchParams.getAll("offer_position[]");
                const posSingle = currentUrl.searchParams.get("offer_position");
                if (posArray && posArray.length > 0) {
                    filterPositions = posArray;
                } else if (posSingle) {
                    filterPositions = [posSingle];
                }

                // Support both offer_tags and offer_tags[]
                let filterTags = currentUrl.searchParams.getAll("offer_tags[]");
                if (!filterTags || filterTags.length === 0) {
                    const tagSingle = currentUrl.searchParams.get("offer_tags");
                    if (tagSingle) filterTags = [tagSingle];
                }

                // Append positions as array params
                filterPositions.forEach(positionId => {
                    const positionInput = document.createElement("input");
                    positionInput.type = "hidden";
                    positionInput.name = "offer_position[]";
                    positionInput.value = positionId;
                    exportForm.appendChild(positionInput);
                });

                // Append tags as array params
                filterTags.forEach(tag => {
                    const tagInput = document.createElement("input");
                    tagInput.type = "hidden";
                    tagInput.name = "offer_tags[]";
                    tagInput.value = tag;
                    exportForm.appendChild(tagInput);
                });
            } else {
                // For individual applications - filter[...] params
                const filterStatus = currentUrl.searchParams.get("filter[application_status]");
                const filterPosition = currentUrl.searchParams.get("filter[offer_position]");
                const filterTags = currentUrl.searchParams.getAll("filter[offer_tags][]");
                
                if (filterStatus) {
                    const statusInput = document.createElement("input");
                    statusInput.type = "hidden";
                    statusInput.name = "filter[application_status]";
                    statusInput.value = filterStatus;
                    exportForm.appendChild(statusInput);
                }
                
                if (filterPosition) {
                    const positionInput = document.createElement("input");
                    positionInput.type = "hidden";
                    positionInput.name = "filter[offer_position]";
                    positionInput.value = filterPosition;
                    exportForm.appendChild(positionInput);
                }
                
                filterTags.forEach(tag => {
                    const tagInput = document.createElement("input");
                    tagInput.type = "hidden";
                    tagInput.name = "filter[offer_tags][]";
                    tagInput.value = tag;
                    exportForm.appendChild(tagInput);
                });
            }
        }
        
        document.body.appendChild(exportForm);
        exportForm.submit();
        document.body.removeChild(exportForm);
        
        exportModal.classList.add("hidden");
    });
}
