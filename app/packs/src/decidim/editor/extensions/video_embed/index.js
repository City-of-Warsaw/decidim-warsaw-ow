import { Node, nodePasteRule, mergeAttributes } from "@tiptap/core";
import { Plugin } from "prosemirror-state";

import { getDictionary } from "src/decidim/refactor/moved/i18n";
import InputDialog from "src/decidim/editor/common/input_dialog";

const YOUTUBE_REGEX = /^(https?:\/\/)?(www\.|music\.)?(youtube\.com|youtu\.be)(.+)?$/;
const YOUTUBE_REGEX_GLOBAL = /^(https?:\/\/)?(www\.|music\.)?(youtube\.com|youtu\.be)(.+)?$/g;
const VIMEO_REGEX = /^(https?:\/\/)?(www\.|player\.)?(vimeo\.com)(.+)?$/;
const VIMEO_REGEX_GLOBAL = /^(https?:\/\/)?(www\.|player\.)?(vimeo\.com)(.+)?$/g;

const isValidYouTubeUrl = (url) => !!url?.match(YOUTUBE_REGEX);
const isValidVimeoUrl = (url) => !!url?.match(VIMEO_REGEX);

const normalizeFloat = (value) => {
  if (value === "left" || value === "right") return value;
  return "none";
};

const getEmbedUrlFromYouTubeUrl = (options) => {
  const embedUrl = "https://www.youtube-nocookie.com/embed/";
  const { url } = options;

  if (!url) return null;

  // already embed
  if (url.includes("/embed/")) {
    return url;
  }

  // youtu.be/<id>
  if (url.includes("youtu.be")) {
    const id = url.split("/").pop();
    if (!id) return null;
    return `${embedUrl}${id}`;
  }

  // youtube.com/watch?v=<id>
  const videoIdRegex = /v=([-\w]+)/gm;
  const matches = videoIdRegex.exec(url);
  if (!matches || !matches[1]) return null;

  const params = {
    ccLoadPolicy: 1,
    modestbranding: 1,
  };

  const urlParams = {};
  Object.keys(params).forEach((key) => {
    const urlKey = key.replace(/[A-Z]/g, (char) => `_${char.toLowerCase()}`);
    urlParams[urlKey] = params[key];
  });

  return `${embedUrl}${matches[1]}?${new URLSearchParams(urlParams)}`;
};

const getEmbedUrlFromVimeoUrl = (options) => {
  const embedUrl = "https://player.vimeo.com/video/";
  const { url } = options;

  if (!url) return null;

  const cleanUrl = url.split("?").shift();
  const id = cleanUrl.split("/").pop();

  return `${embedUrl}${id}`;
};

const getEmbedUrlFromVideoUrl = (options) => {
  const { url } = options;

  if (!url) return null;

  if (isValidYouTubeUrl(url)) return getEmbedUrlFromYouTubeUrl(options);
  if (isValidVimeoUrl(url)) return getEmbedUrlFromVimeoUrl(options);

  return url;
};

/**
 * Video embed extension for the Tiptap editor.
 *
 * Based on the original `@tiptap/extension-youtube`
 * extended for Vimeo and with float left/right support.
 */
export default Node.create({
  name: "videoEmbed",
  draggable: true,

  addOptions() {
    return {
      height: null,
      width: null,
      inline: false,

      // float default:
      defaultFloat: "none",

      // Optional:
      HTMLAttributes: {},
    };
  },

  inline() {
    return this.options.inline;
  },

  group() {
    return this.options.inline ? "inline" : "block";
  },

  // Treat as leaf/atom
  atom: true,

  addAttributes() {
    return {
      src: {
        default: null,
        parseHTML: (element) => {
          // element = iframe
          const wrapper = element?.closest?.("div[data-video-embed]");
          const embedUrl = wrapper?.dataset?.videoEmbed;
          if (embedUrl && embedUrl.length > 0) {
            return embedUrl;
          }
          return element.getAttribute("src");
        },
      },

      title: { default: null },
      width: { default: this.options.width },
      height: { default: this.options.height },
      frameborder: { default: 0 },
      allowfullscreen: { default: true },

      float: {
        default: this.options.defaultFloat,
        parseHTML: (element) => {
          const wrapper = element?.closest?.("div[data-video-embed]");
          const style = wrapper?.getAttribute("style") || "";

          if (style.includes("float: left")) return "left";
          if (style.includes("float: right")) return "right";
          return "none";
        },
      },
    };
  },

  parseHTML() {
    return [{ tag: "div[data-video-embed] div iframe" }];
  },

  addNodeView() {
    return ({ node }) => {
      // Create DOM
      const outer = document.createElement("div");
      outer.classList.add("editor-content-videoEmbed");

      // preserve wrapper for parseHTML
      // (the tag in parseHTML expects div[data-video-embed] div iframe)
      outer.setAttribute("data-video-embed", node.attrs.src || "");

      const inner = document.createElement("div");
      const iframe = document.createElement("iframe");

      iframe.setAttribute("frameborder", "0");
      iframe.setAttribute("allowfullscreen", "true");

      inner.appendChild(iframe);
      outer.appendChild(inner);

      const applyAttrs = (n) => {
        const attrs = n.attrs || {};
        const src = attrs.src || "";
        const title = attrs.title || null;
        const width = attrs.width || null;
        const height = attrs.height || null;
        const float = normalizeFloat(attrs.float);

        // data for parseHTML
        outer.dataset.videoEmbed = src;

        // float styles on wrapper
        if (float === "left") {
          outer.style.float = "left";
        } else if (float === "right") {
          outer.style.float = "right";
        } else {
          outer.style.float = "none";
        }

        // update iframe attrs
        const embedSrc = src ? getEmbedUrlFromVideoUrl({ url: src }) : "";
        if (iframe.getAttribute("src") !== embedSrc) {
          iframe.setAttribute("src", embedSrc);
        }

        if (title) iframe.setAttribute("title", title);
        else iframe.removeAttribute("title");

        if (width) iframe.setAttribute("width", String(width));
        else if (this.options.width) iframe.setAttribute("width", String(this.options.width));
        else iframe.removeAttribute("width");

        if (height) iframe.setAttribute("height", String(height));
        else if (this.options.height) iframe.setAttribute("height", String(this.options.height));
        else iframe.removeAttribute("height");

        // allowfullscreen / frameborder
        iframe.setAttribute("frameborder", String(attrs.frameborder ?? 0));
        if (attrs.allowfullscreen === false) iframe.removeAttribute("allowfullscreen");
        else iframe.setAttribute("allowfullscreen", "true");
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

  addCommands() {
    const i18n = getDictionary("editor.extensions.videoEmbed");

    return {
      setVideo:
        (options) =>
          ({ commands }) => {
            const attrs = {
              ...options,
              float: normalizeFloat(options?.float),
            };

            return commands.insertContent({
              type: this.name,
              attrs,
            });
          },

      setVideoFloat:
        (float) =>
          ({ commands }) => {
            return commands.updateAttributes(this.name, {
              float: normalizeFloat(float),
            });
          },

      videoEmbedDialog:
        () =>
          async ({ dispatch }) => {
            if (!dispatch) return true;

            const videoDialog = new InputDialog(this.editor, {
              inputs: {
                src: { type: "text", label: i18n.urlLabel },
                title: { type: "text", label: i18n.titleLabel },
              },
            });

            let { src, title, float } = this.editor.getAttributes("videoEmbed");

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
              .setVideo({ src, title, float })
              .focus(null, { scrollIntoView: false })
              .run();
          },
    };
  },

  addPasteRules() {
    return [
      nodePasteRule({
        find: YOUTUBE_REGEX_GLOBAL,
        type: this.type,
        getAttributes: (match) => {
          return { src: match.input, title: "", float: "none" };
        },
      }),
      nodePasteRule({
        find: VIMEO_REGEX_GLOBAL,
        type: this.type,
        getAttributes: (match) => {
          return { src: match.input, title: "", float: "none" };
        },
      }),
    ];
  },

  /**
   * Used for SSR/exporting HTML. NodeView handles runtime.
   */
  renderHTML({ HTMLAttributes }) {
    const src = HTMLAttributes.src;
    const embedSrc = getEmbedUrlFromVideoUrl({ url: src });
    const float = normalizeFloat(HTMLAttributes.float);

    const wrapperStyleParts = [];
    if (float === "left") {
      wrapperStyleParts.push("float: left;");
    } else if (float === "right") {
      wrapperStyleParts.push("float: right;");
    } else {
      wrapperStyleParts.push("float: none;");
    }

    // iframe attrs (float is on wrapper)
    const iframeAttrs = { ...HTMLAttributes };
    delete iframeAttrs.float;
    delete iframeAttrs.src;

    return [
      "div",
      mergeAttributes(
        this.options.HTMLAttributes,
        {
          class: "editor-content-videoEmbed",
          "data-video-embed": src,
          style: wrapperStyleParts.join(" "),
        }
      ),
      [
        "div",
        {},
        [
          "iframe",
          mergeAttributes(
            {
              width: this.options.width,
              height: this.options.height,
              src: embedSrc,
            },
            iframeAttrs
          ),
        ],
      ],
    ];
  },

  addProseMirrorPlugins() {
    const editor = this.editor;

    return [
      new Plugin({
        props: {
          handleDoubleClick() {
            if (!editor.isActive("videoEmbed")) {
              return false;
            }

            editor.chain().focus().videoEmbedDialog().run();
            return true;
          },
        },
      }),
    ];
  },
});
