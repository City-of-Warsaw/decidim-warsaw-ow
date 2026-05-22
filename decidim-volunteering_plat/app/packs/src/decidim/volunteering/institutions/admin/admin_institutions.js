// Remove coordinator modal: populate confirm text, set form action, and toggle
// the last-coordinator deletion warning when a trigger button is clicked.
document.addEventListener("DOMContentLoaded", function () {
  const form = document.getElementById("remove-coordinator-form");
  const textEl = document.getElementById("remove-coordinator-text");
  const deletionWarningEl = document.getElementById("remove-coordinator-consequence-deletion");

  if (!form && !textEl) {
    return;
  }

  document.querySelectorAll("[data-dialog-open='remove-coordinator-modal']").forEach(function (button) {
    button.addEventListener("click", function () {
      // Populate confirm text with the user-specific message pre-rendered server-side
      if (textEl && button.dataset.confirmText) {
        textEl.innerHTML = button.dataset.confirmText;
      }

      // Set the form action to the coordinator-specific DELETE URL
      if (form && button.dataset.removeUrl) {
        form.action = button.dataset.removeUrl;
      }

      // Show or hide the "institution will also be deleted" warning
      if (deletionWarningEl) {
        if (button.dataset.isLastCoordinator === "true") {
          deletionWarningEl.classList.remove("hidden");
        } else {
          deletionWarningEl.classList.add("hidden");
        }
      }
    });
  });
});
