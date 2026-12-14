import { clearTableDropdownPosition, positionTableDropdown } from "src/decidim/controllers/dropdown/table_dropdown_position"

describe("positionTableDropdown", () => {
  beforeEach(() => {
    Object.defineProperty(window, "innerWidth", { configurable: true, value: 1024 })
    Object.defineProperty(window, "innerHeight", { configurable: true, value: 768 })
  })

  const buildElements = ({ triggerRect, menuHeight = 120, menuWidth = 180 }) => {
    const trigger = document.createElement("button")
    const menu = document.createElement("ul")

    trigger.getBoundingClientRect = () => triggerRect
    Object.defineProperty(menu, "offsetHeight", { configurable: true, value: menuHeight })
    Object.defineProperty(menu, "offsetWidth", { configurable: true, value: menuWidth })

    return { trigger, menu }
  }

  it("sets a pixel top under the trigger and pins the menu to the viewport", () => {
    const { trigger, menu } = buildElements({
      triggerRect: { top: 100, bottom: 132, right: 400, left: 320, width: 80, height: 32 }
    })

    positionTableDropdown(trigger, menu)

    expect(menu.style.position).toBe("fixed")
    expect(menu.style.top).toBe("132px")
    expect(menu.style.right).toBe("624px")
    expect(menu.style.left).toBe("auto")
  })

  it("opens upward when the menu does not fit below the trigger", () => {
    Object.defineProperty(window, "innerHeight", { configurable: true, value: 200 })

    const { trigger, menu } = buildElements({
      triggerRect: { top: 160, bottom: 190, right: 400, left: 320, width: 80, height: 30 },
      menuHeight: 80
    })

    positionTableDropdown(trigger, menu)

    expect(menu.style.top).toBe("80px")
  })

  it("clears the inline position", () => {
    const { trigger, menu } = buildElements({
      triggerRect: { top: 10, bottom: 40, right: 200, left: 120, width: 80, height: 30 }
    })

    positionTableDropdown(trigger, menu)
    clearTableDropdownPosition(menu)

    expect(menu.style.position).toBe("")
    expect(menu.style.top).toBe("")
    expect(menu.style.right).toBe("")
    expect(menu.style.left).toBe("")
  })
})
