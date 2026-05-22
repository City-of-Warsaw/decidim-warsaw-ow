// Import export modal functionality
import { initializeExportModal } from "../../utils/export_modal";

document.addEventListener("DOMContentLoaded", () => {
  // Initialize export modal for event registrations
  initializeExportModal({
    modalId: "export-event-registrations-modal",
    triggerId: "export-event-registrations-trigger",
    checkboxSelector: ".registration-checkbox",
    allowFiltered: false
  });

  // Initialize export modal for block registrations
  initializeExportModal({
    modalId: "export-block-registrations-modal", 
    triggerId: "export-block-registrations-trigger",
    checkboxSelector: ".registration-checkbox",
    allowFiltered: false
  });

  // Select all functionality
  const selectAllCheckbox = document.getElementById("select-all-registrations");
  const registrationCheckboxes = document.querySelectorAll(".registration-checkbox");

  if (selectAllCheckbox && registrationCheckboxes.length > 0) {
    selectAllCheckbox.addEventListener("change", (e) => {
      registrationCheckboxes.forEach(checkbox => {
        checkbox.checked = e.target.checked;
      });
    });

    // Update select all checkbox based on individual selections
    registrationCheckboxes.forEach(checkbox => {
      checkbox.addEventListener("change", () => {
        const checkedCount = document.querySelectorAll(".registration-checkbox:checked").length;
        selectAllCheckbox.checked = checkedCount === registrationCheckboxes.length;
        selectAllCheckbox.indeterminate = checkedCount > 0 && checkedCount < registrationCheckboxes.length;
      });
    });
  }
});
