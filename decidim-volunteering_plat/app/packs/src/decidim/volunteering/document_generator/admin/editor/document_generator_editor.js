import { Editor } from "@tiptap/core";

import DocumentGeneratorEditorKit from 'src/decidim/volunteering/document_generator/admin/editor/document_generator_editor_kit.js';

import createEditorToolbar from "src/decidim/editor/toolbar";
import { uniqueId } from "src/decidim/editor/common/helpers";

/**
 * Creates a new rich text editor instance.
 *
 * @param {HTMLElement} container The element that contains the editor.
 * @return {Editor} The rich text editor instance.
 */
export default function createDocumentGeneratorEditor(container) {
    const input = container.parentElement.querySelector("input[type=hidden]");
    const label = container.parentElement.querySelector("label");
    const editorContainer = container.querySelector(".editor-input");

    const editorAttributes = { role: "textbox", "aria-multiline": true };
    if (label) {
        const labelId = uniqueId("editorlabel");
        label.setAttribute("id", labelId);
        editorAttributes["aria-labelledby"] = labelId;
    }

    const decidimOptions = {};

    if (input.hasAttribute("maxlength")) {
        decidimOptions.characterCount = { limit: parseInt(input.getAttribute("maxlength"), 10) };
    }

    const editor = new Editor({
        element: editorContainer,
        editorProps: { attributes: editorAttributes },
        content: input.value,
        editable: !input.disabled,
        extensions: [DocumentGeneratorEditorKit.configure(decidimOptions)]
    });

    const toolbar = createEditorToolbar(editor);
    container.insertBefore(toolbar, editorContainer);

    editor.on("update", () => (input.value = editor.getHTML()));

    return editor;
}
