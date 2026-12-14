import { getDictionary } from "src/decidim/refactor/moved/i18n";
import html from "src/decidim/editor/utilities/html";

import remixIconsUrl from "images/decidim/remixicon.symbol.svg";
import owIconsUrl from "images/decidim/ow-icon.symbol.svg";

const createIcon = (iconName) => {
    let iconsUrl = remixIconsUrl;
    let iconScope = "ri";
    if (iconName.startsWith("ow-")) {
      iconsUrl = owIconsUrl;
      iconScope = "ow";
      iconName = iconName.replace("ow-", "");
    }
    return `<svg class="editor-toolbar-icon" role="img" aria-hidden="true">
    <use href="${iconsUrl}#${iconScope}-${iconName}" />
  </svg>`;
};

const createEditorToolbarGroup = () => {
    return html("div").dom((el) => el.classList.add("editor-toolbar-group"));
};

const createEditorToolbarToggle = (editor, { type, label, icon, action, activatable = true }) => {
    return html("button").dom((ctrl) => {
        ctrl.classList.add("editor-toolbar-control");
        ctrl.dataset.editorType = type;
        if (activatable) {
            ctrl.dataset.editorSelectionType = type;
        }
        ctrl.type = "button";
        ctrl.ariaLabel = label;
        ctrl.title = label;
        ctrl.innerHTML = createIcon(icon);
        ctrl.addEventListener("click", (ev) => {
            ev.preventDefault();
            editor.commands.focus();
            action();
        })
    });
};

const createEditorToolbarSelect = (editor, { type, label, options, action, activatable = true }) => {
    return html("select").dom((ctrl) => {
        ctrl.classList.add("editor-toolbar-control", "!pr-8");
        ctrl.dataset.editorType = type;
        if (activatable) {
            ctrl.dataset.editorSelectionType = type;
        }
        ctrl.ariaLabel = label;
        ctrl.title = label;
        options.forEach(({ label: optionLabel, value }) => {
            const option = document.createElement("option");
            option.setAttribute("value", value);
            option.textContent = optionLabel;
            ctrl.appendChild(option);
        });
        ctrl.addEventListener("change", () => {
            editor.commands.focus();
            action(ctrl.value);
        });
    })
};

/**
 * Creates the editor toolbar for the given editor instance.
 *
 * @param {Editor} editor An instance of the rich text editor.
 * @returns {HTMLElement} The toolbar element
 */
export default function createEditorToolbar(editor) {
    const i18n = getDictionary("editor.toolbar");

    const supported = { nodes: [], marks: [], extensions: [] };
    editor.extensionManager.extensions.forEach((ext) => {
        if (ext.type === "node") {
            supported.nodes.push(ext.name);
        } else if (ext.type === "mark") {
            supported.marks.push(ext.name);
        } else if (ext.type === "extension") {
            supported.extensions.push(ext.name);
        }
    });

    // Create the toolbar element
    const toolbar = html("div").
            dom((el) => el.classList.add("editor-toolbar")).
            append(
                    // Text style controls
                    createEditorToolbarGroup(editor).append(
                            createEditorToolbarSelect(editor, {
                                type: "heading",
                                label: i18n["control.heading"],
                                options: [
                                    { value: "normal", label: i18n["textStyle.normal"] },
                                    { value: 2, label: i18n["textStyle.heading"].replace("%level%", 2) },
                                    { value: 3, label: i18n["textStyle.heading"].replace("%level%", 3) },
                                    { value: 4, label: i18n["textStyle.heading"].replace("%level%", 4) },
                                    { value: 5, label: i18n["textStyle.heading"].replace("%level%", 5) },
                                    { value: 6, label: i18n["textStyle.heading"].replace("%level%", 6) }
                                ],
                                action: (value) => {
                                    if (value === "normal") {
                                        editor.commands.setParagraph();
                                    } else {
                                        editor.commands.toggleHeading({ level: parseInt(value, 10) });
                                    }
                                }
                            }).render(supported.nodes.includes("heading")),
                            createEditorToolbarSelect(editor, {
                                type: "lineHeight",
                                label: i18n["control.lineHeight.lineHeight"],
                                activatable: false,
                                options: [
                                    { value: "100%", label: i18n["lineHeight.options.lineHeight100"] },
                                    { value: "125%", label: i18n["lineHeight.options.lineHeight125"] },
                                    { value: "150%", label: i18n["lineHeight.options.lineHeight150"] },
                                    { value: "200%", label: i18n["lineHeight.options.lineHeight200"] },
                                    { value: "250%", label: i18n["lineHeight.options.lineHeight250"] },
                                    { value: "300%", label: i18n["lineHeight.options.lineHeight300"] }
                                ],
                                action: (value) => {
                                    editor.commands.setLineHeight(value);
                                }
                            }).render(supported.extensions.includes("lineHeight")),
                            createEditorToolbarSelect(editor, {
                                type: "letterSpacing",
                                label: i18n["control.letterSpacing"],
                                activatable: false,
                                options: [
                                    { value: "0", label: i18n["letterSpacing.options.letterSpacingDefault"] },
                                    { value: "1px", label: i18n["letterSpacing.options.letterSpacing1px"] },
                                    { value: "2px", label: i18n["letterSpacing.options.letterSpacing2px"] },
                                    { value: "3px", label: i18n["letterSpacing.options.letterSpacing3px"] },
                                    { value: "4px", label: i18n["letterSpacing.options.letterSpacing4px"] },
                                    { value: "5px", label: i18n["letterSpacing.options.letterSpacing5px"] },
                                    { value: "6px", label: i18n["letterSpacing.options.letterSpacing6px"] },
                                    { value: "7px", label: i18n["letterSpacing.options.letterSpacing7px"] },
                                    { value: "8px", label: i18n["letterSpacing.options.letterSpacing8px"] },
                                    { value: "9px", label: i18n["letterSpacing.options.letterSpacing9px"] },
                                    { value: "10px", label: i18n["letterSpacing.options.letterSpacing10px"] },
                                ],
                                action: (value) => {
                                    editor.commands.setLetterSpacing(value);
                                }
                            }).render(supported.extensions.includes("letterSpacing"))
                    )
            ).
            append(
                    // Basic styling controls
                    createEditorToolbarGroup(editor).append(
                            createEditorToolbarToggle(editor, {
                                type: "bold",
                                icon: "bold",
                                label: i18n["control.bold"],
                                action: () => editor.commands.toggleBold()
                            }).render(supported.marks.includes("bold")),
                            createEditorToolbarToggle(editor, {
                                type: "italic",
                                icon: "italic",
                                label: i18n["control.italic"],
                                action: () => editor.commands.toggleItalic()
                            }).render(supported.marks.includes("italic")),
                            createEditorToolbarToggle(editor, {
                                type: "underline",
                                icon: "underline",
                                label: i18n["control.underline"],
                                action: () => editor.commands.toggleUnderline()
                            }).render(supported.marks.includes("underline")),
                            createEditorToolbarToggle(editor, {
                                type: "hardBreak",
                                icon: "text-wrap",
                                label: i18n["control.hardBreak"],
                                activatable: false,
                                action: () => editor.commands.setHardBreak()
                            }).render(supported.nodes.includes("hardBreak"))
                    )
            ).
            append(
                    // List controls
                    createEditorToolbarGroup(editor).append(
                            createEditorToolbarToggle(editor, {
                                type: "textAlign",
                                icon: "align-left",
                                label: i18n["control.textAlign.left"],
                                action: () => editor.commands.setTextAlign('left')
                            }).render(supported.extensions.includes("textAlign")),
                            createEditorToolbarToggle(editor, {
                                type: "textAlign",
                                icon: "align-center",
                                label: i18n["control.textAlign.center"],
                                action: () => editor.commands.setTextAlign('center')
                            }).render(supported.extensions.includes("textAlign")),
                            createEditorToolbarToggle(editor, {
                                type: "textAlign",
                                icon: "align-right",
                                label: i18n["control.textAlign.right"],
                                action: () => editor.commands.setTextAlign('right')
                            }).render(supported.extensions.includes("textAlign")),
                            createEditorToolbarToggle(editor, {
                                type: "textAlign",
                                icon: "align-justify",
                                label: i18n["control.textAlign.justify"],
                                action: () => editor.commands.setTextAlign('justify')
                            }).render(supported.extensions.includes("textAlign")),
                            createEditorToolbarToggle(editor, {
                                type: "orderedList",
                                icon: "list-ordered",
                                label: i18n["control.orderedList"],
                                action: () => editor.commands.toggleOrderedList()
                            }).render(supported.nodes.includes("orderedList")),
                            createEditorToolbarToggle(editor, {
                                type: "bulletList",
                                icon: "list-unordered",
                                label: i18n["control.bulletList"],
                                action: () => editor.commands.toggleBulletList()
                            }).render(supported.nodes.includes("bulletList")),
                            createEditorToolbarToggle(editor, {
                                type: "horizontalRule",
                                icon: "separator",
                                label: i18n["control.horizontalRule"],
                                action: () => editor.commands.setHorizontalRule()
                            }).render(supported.nodes.includes("horizontalRule"))
                    )
            ).
            append(
                    // Link and erase styles
                    createEditorToolbarGroup(editor).append(
                            createEditorToolbarToggle(editor, {
                                type: "link",
                                icon: "link",
                                label: i18n["control.link"],
                                action: () => editor.commands.linkDialog()
                            }).render(supported.marks.includes("link")),
                            createEditorToolbarToggle(editor, {
                                type: "common:eraseStyles",
                                icon: "eraser-line",
                                label: i18n["control.common.eraseStyles"],
                                activatable: false,
                                action: () => {
                                    if (editor.isActive("link") && editor.view.state.selection.empty) {
                                        const originalPos = editor.view.state.selection.anchor;
                                        editor.chain().focus().extendMarkRange("link").unsetLink().setTextSelection(originalPos).run();
                                    } else {
                                        editor.chain().focus().clearNodes().unsetAllMarks().run();
                                    }
                                }
                            }).render(
                                    supported.nodes.includes("heading") ||
                                    supported.marks.includes("bold") ||
                                    supported.marks.includes("italic") ||
                                    supported.marks.includes("underline") ||
                                    supported.nodes.includes("hardBreak") ||
                                    supported.nodes.includes("orderedList") ||
                                    supported.nodes.includes("bulletList") ||
                                    supported.marks.includes("link")
                            )
                    )
            ).
            append(
                    // Block styling
                    createEditorToolbarGroup(editor).append(
                            createEditorToolbarToggle(editor, {
                                type: "codeBlock",
                                icon: "code-line",
                                label: i18n["control.codeBlock"],
                                action: () => editor.commands.toggleCodeBlock()
                            }).render(supported.nodes.includes("codeBlock")),
                            createEditorToolbarToggle(editor, {
                                type: "sourceCode",
                                icon: "html5-line",
                                label: i18n["control.sourceCode"],
                                action: () => editor.commands.showSourceCode()
                            }).render(supported.nodes.includes("sourceCode")),
                            createEditorToolbarToggle(editor, {
                                type: "blockquote",
                                icon: "double-quotes-l",
                                label: i18n["control.blockquote"],
                                action: () => editor.commands.toggleBlockquote()
                            }).render(supported.nodes.includes("blockquote"))
                    )
            ).
            append(
                    // Indent and outdent
                    createEditorToolbarGroup(editor).append(
                            createEditorToolbarToggle(editor, {
                                type: "indent:indent",
                                icon: "indent-increase",
                                label: i18n["control.indent.indent"],
                                activatable: false,
                                action: () => editor.commands.indent()
                            }).render(supported.extensions.includes("indent")),
                            createEditorToolbarToggle(editor, {
                                type: "indent:outdent",
                                icon: "indent-decrease",
                                label: i18n["control.indent.outdent"],
                                activatable: false,
                                action: () => editor.commands.outdent()
                            }).render(supported.extensions.includes("indent"))
                    )
            ).
            append(
                    // History
                    createEditorToolbarGroup(editor).append(
                            createEditorToolbarToggle(editor, {
                                type: "history:undo",
                                icon: "arrow-go-back-line",
                                label: i18n["control.history.undo"],
                                activatable: false,
                                action: () => editor.commands.undo()
                            }).render(supported.extensions.includes("history")),
                            createEditorToolbarToggle(editor, {
                                type: "history:redo",
                                icon: "arrow-go-forward-line",
                                label: i18n["control.history.redo"],
                                activatable: false,
                                action: () => editor.commands.redo()
                            }).render(supported.extensions.includes("history"))
                    )
            ).
            append(
                    // Multimedia
                    createEditorToolbarGroup(editor).append(
                            createEditorToolbarToggle(editor, {
                                type: "videoEmbed",
                                icon: "video-line",
                                label: i18n["control.videoEmbed"],
                                action: () => editor.commands.videoEmbedDialog()
                            }).render(supported.nodes.includes("videoEmbed")),
                            createEditorToolbarToggle(editor, {
                                type: "image",
                                icon: "image-line",
                                label: i18n["control.image"],
                                action: () => editor.commands.imageDialog()
                            }).render(supported.nodes.includes("image")),
                            createEditorToolbarToggle(editor, {
                                type: "repository",
                                icon: "folder-line",
                                label: i18n["control.repository"],
                                action: () => editor.commands.insertFileDialog()
                            }).render(supported.nodes.includes("repository"))
                    )
            ).
            append(
                    // Table
                    createEditorToolbarGroup(editor).append(
                            createEditorToolbarToggle(editor, {
                                type: "table",
                                icon: "table-line",
                                label: i18n["control.table.add_table"],
                                action: () => editor.commands.insertTable()
                            }).render(supported.nodes.includes("table")),
                            createEditorToolbarToggle(editor, {
                                type: "table",
                                icon: "insert-column-left",
                                label: i18n["control.table.add_column_before"],
                                action: () => editor.commands.addColumnBefore()
                            }).render(supported.nodes.includes("table")),
                            createEditorToolbarToggle(editor, {
                                type: "table",
                                icon: "insert-column-right",
                                label: i18n["control.table.add_column_after"],
                                action: () => editor.commands.addColumnAfter()
                            }).render(supported.nodes.includes("table")),
                            createEditorToolbarToggle(editor, {
                                type: "table",
                                icon: "insert-row-top",
                                label: i18n["control.table.add_row_before"],
                                action: () => editor.commands.addRowBefore()
                            }).render(supported.nodes.includes("table")),
                            createEditorToolbarToggle(editor, {
                                type: "table",
                                icon: "insert-row-bottom",
                                label: i18n["control.table.add_row_after"],
                                action: () => editor.commands.addRowAfter()
                            }).render(supported.nodes.includes("table")),
                            createEditorToolbarToggle(editor, {
                                type: "table",
                                icon: "split-cells-horizontal",
                                label: i18n["control.table.split_cell"],
                                action: () => editor.commands.splitCell()
                            }).render(supported.nodes.includes("table")),
                            createEditorToolbarToggle(editor, {
                                type: "table",
                                icon: "merge-cells-horizontal",
                                label: i18n["control.table.merge_cells"],
                                action: () => editor.commands.mergeCells()
                            }).render(supported.nodes.includes("table")),
                            createEditorToolbarToggle(editor, {
                                type: "table",
                                icon: "delete-column",
                                label: i18n["control.table.delete_column"],
                                action: () => editor.commands.deleteColumn()
                            }).render(supported.nodes.includes("table")),
                            createEditorToolbarToggle(editor, {
                                type: "table",
                                icon: "delete-row",
                                label: i18n["control.table.delete_row"],
                                action: () => editor.commands.deleteRow()
                            }).render(supported.nodes.includes("table")),
                            createEditorToolbarToggle(editor, {
                                type: "float",
                                icon: "ow-tiptap-float-left",
                                label: i18n["control.float.left"],
                                action: () => editor.commands.setFloat('left')
                            }).render(supported.extensions.includes("float")),
                            createEditorToolbarToggle(editor, {
                                type: "float",
                                icon: "ow-tiptap-float-right",
                                label: i18n["control.float.right"],
                              action: () => editor.commands.setFloat('right')
                            }).render(supported.extensions.includes("float")),
                            createEditorToolbarToggle(editor, {
                                type: "float",
                                icon: "ow-tiptap-float-none",
                                label: i18n["control.float.clear"],
                              action: () => editor.commands.setFloat('none')
                            }).render(supported.extensions.includes("float"))
                    )
            ).
            render()
    ;

    const selectionControls = toolbar.querySelectorAll(".editor-toolbar-control[data-editor-selection-type]");
    const headingSelect = toolbar.querySelector(".editor-toolbar-control[data-editor-type='heading']");
    const selectionUpdated = () => {
        if (editor.isActive("heading")) {
            const { level } = editor.getAttributes("heading");
            headingSelect.value = `${level}`;
        } else if (headingSelect) {
            headingSelect.value = "normal";
        }

        selectionControls.forEach((ctrl) => {
            if (editor.isActive(ctrl.dataset.editorSelectionType)) {
                ctrl.classList.add("active");
            } else {
                ctrl.classList.remove("active");
            }
        });
    }
    editor.on("update", selectionUpdated);
    editor.on("selectionUpdate", selectionUpdated);

    return toolbar;
};
