// Auto-initializes any [data-bulk-selection-bar] elements on the page.
// Updates the selected count and shows/hides the bar as checkboxes change.
//
// Usage (Ruby helper handles the HTML, this script runs globally):
//   bulk_selection_bar(checkbox_selector: ".js-check-all-foo") { ... }

export function initializeBulkSelectionBar(bar) {
    const checkboxSelector = bar.dataset.checkboxSelector;
    const countEl = bar.querySelector("[data-selected-count]");
    const selectionActionsContainer = bar.querySelector(".bulk-selection-bar__selection-actions");
    const selectionCounterContent = bar.querySelector(".bulk-selection-bar__counter-content");
    const resultsCounterContent = bar.querySelector(".bulk-selection-bar__results-counter-content");

    if (!checkboxSelector) return;

    const update = () => {
        const count = document.querySelectorAll(`${checkboxSelector}:checked`).length;
        if (countEl) countEl.textContent = count;
        resultsCounterContent.classList.toggle('hidden', count > 0);
        selectionCounterContent.classList.toggle('visible', count > 0);
        if (selectionActionsContainer) {
            selectionActionsContainer.classList.toggle("visible", count > 0);
        }
    };

    document.addEventListener("change", (e) => {
        if (e.target.matches(checkboxSelector) || e.target.id === "js-check-all") {
            update();
        }
    });
}

$(() => {
    document.querySelectorAll("[data-bulk-selection-bar]").forEach(initializeBulkSelectionBar);
});
