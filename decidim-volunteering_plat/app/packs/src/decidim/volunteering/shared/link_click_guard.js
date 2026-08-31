const SELECTOR = "[data-disable-on-click]";
const IN_PROGRESS_ATTR = "data-click-in-progress";

let initialized = false;

/**
 * Marks the link as clicked so subsequent clicks are ignored.
 * @param {HTMLElement} link
 * @private
 */
function markInProgress(link) {
  link.setAttribute(IN_PROGRESS_ATTR, "true");
  link.setAttribute("aria-disabled", "true");
  link.classList.add("pointer-events-none", "opacity-50");
}

/**
 * Returns true when the link was already clicked.
 * @param {HTMLElement} link
 * @returns {boolean}
 * @private
 */
function isInProgress(link) {
  return link.getAttribute(IN_PROGRESS_ATTR) === "true" || link.getAttribute("aria-disabled") === "true";
}

/**
 * Handles clicks on links marked with data-disable-on-click.
 * First click is allowed (so Rails UJS can submit method: :delete).
 * Further clicks are blocked in the capture phase.
 * @param {MouseEvent} event
 * @private
 */
function handleClick(event) {
  const link = event.target.closest(SELECTOR);
  if (!link) {
    return;
  }

  if (isInProgress(link)) {
    event.preventDefault();
    event.stopImmediatePropagation();
    return;
  }

  markInProgress(link);
}

/**
 * Registers a single document-level click listener that disables
 * marked links after the first click.
 */
export function initLinkClickGuard() {
  if (initialized) {
    return;
  }

  document.addEventListener("click", handleClick, true);
  initialized = true;
}
