const MENU_Z_INDEX = "40"
const VIEWPORT_MARGIN = 8

/**
 * Place an action menu under its trigger with an explicit top offset.
 *
 * `.table-scroll` keeps `overflow-x: auto` so wide tables stay inside the
 * viewport. That also clips an absolutely positioned menu. Pinning the menu
 * with `position: fixed` and a pixel `top` keeps it attached to the trigger
 * without releasing the table scroll.
 *
 * @param {HTMLElement} trigger - The dropdown button inside `.table-scroll`.
 * @param {HTMLElement} menu - The menu element controlled by the trigger.
 * @returns {void}
 */
export function positionTableDropdown(trigger, menu) {
  const triggerRect = trigger.getBoundingClientRect()
  const menuHeight = menu.offsetHeight
  const menuWidth = menu.offsetWidth
  const spaceBelow = window.innerHeight - triggerRect.bottom
  const opensUpward = spaceBelow < menuHeight && triggerRect.top > menuHeight
  const top = opensUpward ? triggerRect.top - menuHeight : triggerRect.bottom

  let right = window.innerWidth - triggerRect.right

  if (right + menuWidth > window.innerWidth - VIEWPORT_MARGIN) {
    right = Math.max(window.innerWidth - menuWidth - VIEWPORT_MARGIN, 0)
  }

  menu.style.position = "fixed"
  menu.style.top = `${Math.round(top)}px`
  menu.style.right = `${Math.round(Math.max(right, 0))}px`
  menu.style.left = "auto"
  menu.style.zIndex = MENU_Z_INDEX
}

/**
 * Remove the inline position applied while the menu is open.
 *
 * @param {HTMLElement} menu - The menu element to reset.
 * @returns {void}
 */
export function clearTableDropdownPosition(menu) {
  menu.style.position = ""
  menu.style.top = ""
  menu.style.right = ""
  menu.style.left = ""
  menu.style.zIndex = ""
}

/**
 * Keep action menus inside scrollable admin tables positioned under the trigger.
 *
 * @returns {void}
 */
export function initTableDropdownPosition() {
  if (document.documentElement.dataset.tableDropdownPosition === "true") {
    return
  }

  document.documentElement.dataset.tableDropdownPosition = "true"

  const syncMenu = (trigger) => {
    if (!(trigger instanceof HTMLElement) || !trigger.matches("[data-controller~='dropdown']")) {
      return
    }

    if (!trigger.closest(".table-scroll")) {
      return
    }

    const menu = document.getElementById(trigger.dataset.target || "")

    if (!menu) {
      return
    }

    if (trigger.getAttribute("aria-expanded") === "true") {
      positionTableDropdown(trigger, menu)
    } else {
      clearTableDropdownPosition(menu)
    }
  }

  const observer = new MutationObserver((mutations) => {
    mutations.forEach((mutation) => {
      window.requestAnimationFrame(() => syncMenu(mutation.target))
    })
  })

  observer.observe(document.documentElement, {
    attributes: true,
    attributeFilter: ["aria-expanded"],
    subtree: true
  })

  const repositionOpenMenus = () => {
    document.querySelectorAll(".table-scroll [data-controller~='dropdown'][aria-expanded='true']").forEach((trigger) => {
      syncMenu(trigger)
    })
  }

  window.addEventListener("scroll", repositionOpenMenus, true)
  window.addEventListener("resize", repositionOpenMenus)
}
