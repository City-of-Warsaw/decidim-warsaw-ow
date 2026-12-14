import TooltipController from "src/decidim/controllers/tooltip/controller"

// Keep the tooltip box, including the rotated arrow, inside the viewport.
const VIEWPORT_MARGIN = 16

const originalPositionTooltip = TooltipController.prototype.positionTooltip

/**
 * Keep the tooltip inside the viewport.
 *
 * Decidim places `left` on the trigger and shifts the box with
 * `--tw-translate-x`. The layout box still starts at the trigger and
 * extends by the full tooltip width, so a trigger near the right edge
 * paints past the viewport and grows a horizontal scrollbar.
 * Drop that horizontal shift and pin `left` to the visible position,
 * then move `--arrow-offset` so the arrow stays on the trigger.
 *
 * @returns {void}
 */
TooltipController.prototype.positionTooltip = function positionTooltip() {
  originalPositionTooltip.call(this)
  this.constrainTooltipToViewport()
}

/**
 * Clamp the tooltip to the viewport and realign its arrow.
 * @returns {void}
 */
TooltipController.prototype.constrainTooltipToViewport = function constrainTooltipToViewport() {
  const tooltip = this.tooltip

  if (!(tooltip instanceof HTMLElement) || !tooltip.isConnected) {
    return
  }

  const anchorX = parseFloat(tooltip.style.left)

  if (Number.isNaN(anchorX)) {
    return
  }

  // Measure the stylesheet position. A previous opening leaves inline
  // overrides that would hide the real translate.
  tooltip.style.removeProperty("--tw-translate-x")
  tooltip.style.maxWidth = ""
  tooltip.style.overflowWrap = ""

  const viewportWidth = document.documentElement.clientWidth
  const availableWidth = Math.max(viewportWidth - (VIEWPORT_MARGIN * 2), 0)
  let width = tooltip.offsetWidth

  if (availableWidth > 0 && width > availableWidth) {
    tooltip.style.maxWidth = `${availableWidth}px`
    tooltip.style.overflowWrap = "break-word"
    width = tooltip.offsetWidth
  }

  if (!width) {
    return
  }

  const rect = tooltip.getBoundingClientRect()
  const minLeft = window.scrollX + VIEWPORT_MARGIN
  const maxLeft = window.scrollX + viewportWidth - VIEWPORT_MARGIN - width
  let visualLeft = window.scrollX + rect.left

  if (maxLeft >= minLeft) {
    visualLeft = Math.min(Math.max(visualLeft, minLeft), maxLeft)
  } else {
    visualLeft = minLeft
  }

  tooltip.style.setProperty("--tw-translate-x", "0px")
  tooltip.style.left = `${visualLeft}px`

  if (!tooltip.classList.contains("top") && !tooltip.classList.contains("bottom")) {
    return
  }

  const arrowFromLeft = Math.min(Math.max(anchorX - visualLeft, 0), width)
  const arrowOffset = ((width - arrowFromLeft) / width) * 100

  tooltip.style.setProperty("--arrow-offset", `${arrowOffset}%`)
}

/**
 * Show the tooltip unless its trigger element is marked with
 * `data-tooltip-disabled="true"`.
 * @param {Event} event - The event that triggered the tooltip
 * @returns {void}
 */
TooltipController.prototype.showTooltip = function showTooltip(event) {
  if (!this.tooltip || this.element.getAttribute("data-tooltip-disabled") === "true") {
    return;
  }

  if (event) {
    event.preventDefault()
  }

  // remove any previous tooltip from the DOM, in order to avoid overlaps
  this.removeAllTooltips()

  document.body.appendChild(this.tooltip)
  this.element.setAttribute("aria-describedby", this.tooltip.id)

  // the position must be calculated once the event has been triggered
  // in that way, we ensure the container position is that we want
  // otherwise, the trigger could be hidden or misplaced
  this.positionTooltip()

  this.tooltip.setAttribute("aria-hidden", false)

  // sleep time before hiding the element from the DOM
  setTimeout(() => document.addEventListener("click", this.outsideClickHandler))
}

