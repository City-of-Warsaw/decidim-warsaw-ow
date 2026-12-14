import {Extension} from "@tiptap/core";

export default Extension.create({
    name: "letterSpacing",
    addOptions() {
        return {
            types: ["heading", "paragraph"],
            spacings: ["0", "1px", "2px", "3px", "4px", "5px", "6px", "7px", "8px", "9px", "10px"],
            defaultLetterSpace: "0",
        };
    },
    addGlobalAttributes() {
        return [
            {
                types: this.options.types,
                attributes: {
                    letterSpacing: {
                        default: this.options.defaultLetterSpace,
                        parseHTML: (element) => element.style.letterSpacing,
                        renderHTML: (attributes) => {
                            if (!attributes.letterSpacing) {
                                return {};
                            }
                            return {
                                style: `letter-spacing: ${attributes.letterSpacing}`,
                            };
                        },
                    },
                },
            },
        ];
    },
    addCommands() {
        return {
            setLetterSpacing:
                    (letterSpacing) =>
                            ({commands}) => {
                                return this.options.types
                                        .map((type) => commands.updateAttributes(type, { letterSpacing }))
                                        .some((response) => response);
                            },
        };
    },
});
