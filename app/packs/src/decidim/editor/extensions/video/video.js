import { Node, mergeAttributes } from "@tiptap/core";
import { Plugin } from "prosemirror-state";

import { getDictionary } from "src/decidim/refactor/moved/i18n";
import InputDialog from "src/decidim/editor/common/input_dialog";

const normalizeFloat = (value) => {
    if (value === "left" || value === "right") return value;
    return "none";
};

export default Node.create({
    name: "video",
    draggable: true,

    inline() {
        return this.options.inline;
    },

    group() {
        return this.options.inline ? "inline" : "block";
    },

    addNodeView() {
        return ({ node }) => {

            // Create DOM
            const outer = document.createElement("figure");
            outer.classList.add("editor-content-videoEmbed");

            // preserve wrapper for parseHTML
            // (the tag in parseHTML expects div[data-video-embed] div vide)
            outer.setAttribute("data-internal-video-embed", node.attrs.src || "");

            const video = document.createElement("video");

            outer.appendChild(video);

            const applyAttrs = (n) => {
                const attrs = n.attrs || {};
                const src = attrs.src || "";
                const title = attrs.title || null;
                const width = attrs.width || null;
                const height = attrs.height || null;
                const float = normalizeFloat(attrs.float);

                // data for parseHTML
                outer.dataset.videoEmbed = src;

                let videoTitle = outer.querySelector("figcaption");

                // float styles on wrapper
                if (float === "left") {
                    outer.style.float = "left";
                } else if (float === "right") {
                    outer.style.float = "right";
                } else {
                    outer.style.float = "none";
                }

                video.setAttribute("src", src)

                if (title) {
                    video.setAttribute("title", title);
                    if (!videoTitle) {
                        videoTitle = document.createElement("figcaption");
                        videoTitle.classList.add("video-title", "font-semibold");
                        outer.insertBefore(videoTitle, video);
                    }
                    videoTitle.innerText = title;
                } else {
                    video.removeAttribute("title");
                    if (videoTitle) {
                        videoTitle.remove();
                        videoTitle = null;
                    }
                }

                if (width) video.setAttribute("width", String(width));
                else if (this.options.width) video.setAttribute("width", String(this.options.width));
                else video.removeAttribute("width");

                if (height) video.setAttribute("height", String(height));
                else if (this.options.height) video.setAttribute("height", String(this.options.height));
                else video.removeAttribute("height");
            };

            // initial apply
            applyAttrs(node);

            return {
                dom: outer,

                update: (updatedNode) => {
                    if (updatedNode.type !== node.type) {
                        return false;
                    }

                    applyAttrs(updatedNode);
                    return true;
                },
            };
        };
    },

    addOptions() {
        return {
            inline: false,
            allowBase64: false,
            HTMLAttributes: {},
        };
    },

    addAttributes() {
        return {
            src: { default: null, parseHTML: (element) => {
                    const wrapper = element?.closest?.("figure[data-internal-video-embed]");
                    const embedUrl = wrapper?.dataset?.videoEmbed;
                    if (embedUrl && embedUrl.length > 0) {
                        return embedUrl;
                    }
                    return element.getAttribute("src");
                }, },
            preload: { default: 'metadata' },
            title: { default: null }
        };
    },

    parseHTML() {
        return [
            {
                tag: 'figure[data-internal-video-embed]',
                getAttrs: (dom) => {
                    const src = dom.querySelector("video")?.getAttribute("src");
                    const titleElement = dom.querySelector(".video-title");
                    return {
                        src,
                        title: titleElement ? titleElement.innerText : null,
                        float: normalizeFloat(dom.style.float),
                    };
                },
            },
        ];
    },

    renderHTML({HTMLAttributes}) {
        const src = HTMLAttributes.src;
        const float = normalizeFloat(HTMLAttributes.float);

        const wrapperStyleParts = [];
        if (float === "left") {
            wrapperStyleParts.push("float: left;");
        } else if (float === "right") {
            wrapperStyleParts.push("float: right;");
        } else {
            wrapperStyleParts.push("float: none;");
        }
        // video attrs (float is on wrapper)
        const videoAttrs = {...HTMLAttributes};
        delete videoAttrs.float;
        delete videoAttrs.src;

        const childNodes = [];
        if (videoAttrs.title) {
            childNodes.push([ "figcaption", { class: "video-title" }, videoAttrs.title ]);
        }
        childNodes.push([ "video", mergeAttributes({ src, controls: true, }, videoAttrs )]);

        return [
            "figure",
            mergeAttributes(
              this.options.HTMLAttributes,
              {
                  class: "editor-content-videoEmbed",
                  "data-internal-video-embed": src,
                  style: wrapperStyleParts.join(" "),
              }
            ),
            ...childNodes
        ];
    },

    addCommands() {
        const i18n = getDictionary("editor.extensions.videoEmbed");

        return {
            setInternalVideo:
              (options) =>
                ({ commands }) => {
                    const attrs = {
                        ...options,
                        controls: true,
                        float: normalizeFloat(options?.float),
                    };

                    return commands.insertContent({
                        type: this.name,
                        attrs
                    });
                },
            videoDialog: () =>
              async ({ dispatch }) => {
                  if (!dispatch) return true;

                  const videoDialog = new InputDialog(this.editor, {
                      inputs: {
                          src: { type: "text", label: i18n.urlLabel },
                          title: { type: "text", label: i18n.titleLabel },
                      },
                  });

                  let { src, title, float } = this.editor.getAttributes("video");

                  const dialogState = await videoDialog.toggle({
                      src,
                      title,
                      float: normalizeFloat(float),
                  });

                  if (dialogState !== "save") return false;

                  src = videoDialog.getValue("src");
                  title = videoDialog.getValue("title");
                  float = normalizeFloat(videoDialog.getValue("float"));

                  if (title && title.trim().length < 1) {
                      title = null;
                  }

                  if (!src || src.length < 1) {
                      this.editor.commands.focus(null, { scrollIntoView: false });
                      return false;
                  }

                  return this.editor
                    .chain()
                    .setInternalVideo({ src, title, float })
                    .focus(null, { scrollIntoView: false })
                    .run();
              },
        };
    },

    addProseMirrorPlugins() {
        const editor = this.editor;

        return [
            new Plugin({
                props: {
                    handleDoubleClick() {
                        if (!editor.isActive("video")) {
                            return false;
                        }

                        editor.chain().focus().videoDialog().run();
                        return true;
                    },
                },
            }),
        ];
    },
});
