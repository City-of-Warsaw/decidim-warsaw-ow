const DESKTOP_BREAKPOINT = '1024px';

const historyButton = document.getElementById("history-button");
const previewButton = document.getElementById("preview-button");
const history = document.getElementById("history");
const preview = document.getElementById("preview");
const manageApplicationButton = document.getElementById("manage-application-button");
const detailsTree = document.getElementById("details-tree");
const mainContentContainer = document.getElementById("main-content-container");
const closeDetailsTreeButton = document.getElementById("close-details-tree-btn");

if (historyButton) {
    historyButton.addEventListener("click", () => {
        history.classList.remove("hidden");
        preview.classList.add("hidden");
        historyButton.classList.add("bg-primary-50");
        previewButton.classList.remove("bg-primary-50");
    });
}

if (previewButton) {
    previewButton.addEventListener("click", () => {
        history.classList.add("hidden");
        preview.classList.remove("hidden");
        previewButton.classList.add("bg-primary-50");
        historyButton.classList.remove("bg-primary-50");
    });
}

if (manageApplicationButton) {
    manageApplicationButton.addEventListener("click", () => {
        detailsTree.classList.remove("hidden");
        mainContentContainer.classList.toggle("hidden");
        document.body.classList.add('overflow-hidden');
    });
}

if (closeDetailsTreeButton) {
    closeDetailsTreeButton.addEventListener("click", () => {
        detailsTree.classList.add("hidden");
        mainContentContainer.classList.remove("hidden");
        document.body.classList.remove('overflow-hidden');
    });
}

window.matchMedia(`(min-width: ${DESKTOP_BREAKPOINT})`).addEventListener('change', () => {
    detailsTree.classList.add("hidden");
    mainContentContainer.classList.remove("hidden");
    document.body.classList.remove('overflow-hidden');
});
