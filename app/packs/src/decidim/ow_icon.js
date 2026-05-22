const DEFAULT_ATTRIBUTES = {
    role: "img",
    "aria-hidden": "true"
};

/**
 * Generates a Decidim icon element from OW icons set and returns it as a HTML element.
 * @param {String} iconKey - the key of the icon to be generated
 * @param {Object} attributes - extra attributes to define for the icon SVG
 * @returns {SVGSVGElement} - Returns nothing.
 */
export default function icon(iconKey, attributes = {}) {
    const iconAttributes = { ...DEFAULT_ATTRIBUTES, ...attributes };
    const htmlAttributes = { width: "1em", height: "1em" };

    Object.keys(iconAttributes).forEach((key) => {
        // Convert the key to dash-format.
        const newKey = key.replace(/([A-Z])/g, (ucw) => `-${ucw[0].toLowerCase()}`);
        if (typeof htmlAttributes[key] === "undefined") {
            htmlAttributes[newKey] = iconAttributes[key];
        } else {
            htmlAttributes[newKey] = `${htmlAttributes[newKey]} ${iconAttributes[key]}`;
        }
    });

    const svg = document.createElementNS('http://www.w3.org/2000/svg', "svg")
    const use = document.createElementNS('http://www.w3.org/2000/svg', 'use')
    const title = document.createElement("title")

    title.innerHTML = iconAttributes.title || iconAttributes.ariaLabel || iconKey
    use.setAttributeNS(null, "href", `${window.Decidim.config.get("ow_icons_path")}#ow-${iconKey}`)
    Object.entries(htmlAttributes).forEach(([key, value]) => svg.setAttribute(key, value))

    svg.appendChild(title)
    svg.appendChild(use)

    return svg;
}