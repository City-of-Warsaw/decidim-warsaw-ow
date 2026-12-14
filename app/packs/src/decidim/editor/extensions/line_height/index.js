import {Extension} from "@tiptap/core";

export const LineHeight = Extension.create({
    name: "lineHeight",

    addOptions() {
        return {
            types: ["heading", "paragraph"],
            heights: ["100%", "125%", "150%", "200%", "250%", "300%"],
            defaultHeight: "150%",
        };
    },

    addGlobalAttributes() {
        return [
            {
                types: this.options.types,
                attributes: {
                    lineHeight: {
                        default: this.options.defaultHeight,
                        parseHTML: (element) =>
                                element.style.lineHeight || this.options.defaultHeight,
                        renderHTML: (attributes) => {
                            if (attributes.lineHeight === this.options.defaultHeight) {
                                return {};
                            }

                            return {style: `line-height: ${attributes.lineHeight}`};
                        },
                    },
                },
            },
        ];
    },

    addCommands() {
        return {
            setLineHeight:
                    (height) =>
                            ({commands}) => {
                                if (!this.options.heights.includes(height)) {
                                    return false;
                                }

                                return this.options.types
                                        .map((type) => commands.updateAttributes(type, {lineHeight: height}))
                                        .some((response) => response);
                            },

            unsetLineHeight:
                    () =>
                            ({commands}) => {
                                return this.options.types
                                        .map((type) => commands.resetAttributes(type, "lineHeight"))
                                        .some((response) => response);
                            },
        };
    },
});

export default LineHeight
