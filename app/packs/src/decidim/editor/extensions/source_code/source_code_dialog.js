import Dialog from "a11y-dialog-component";

import { getDictionary } from "src/decidim/refactor/moved/i18n";
import { uniqueId } from "src/decidim/editor/common/helpers";
import { edit } from "ace-builds";
import "ace-builds/src-noconflict/ext-language_tools";
import "ace-builds/src-noconflict/mode-html";

export default class SourceCodeDialog {
    constructor(editor) {
        this.editor = editor;
        this.editorId = uniqueId("source-code-editor");
        this.element = document.createElement("div");
        this.element.dataset.dialog = `${Math.random().toString(36).slice(2)}`;

        const i18n = getDictionary("editor.inputDialog");

        const uniq = this.element.dataset.dialog;
        this.element.innerHTML = `
      <div id="${uniq}-content">
        <button type="button" data-dialog-close="${uniq}" data-dialog-closable="" aria-label="${i18n.close}">&times</button>
        <div data-dialog-container>
          <form class="form-defaults form">
            <div class="form__wrapper">
                <div id="${this.editorId}" class="source-code-editor"></div>
            </div>
          </form>
        </div>
        <div data-dialog-actions>
          <button type="button" class="button button__sm md:button__lg button__transparent-secondary" data-action="cancel">${i18n["buttons.cancel"]}</button>
          <button type="button" class="button button__sm md:button__lg button__secondary" data-action="save">${i18n["buttons.save"]}</button>
        </div>
      </div>
    `;
        document.body.appendChild(this.element);

        this.dialog = new Dialog(`[data-dialog="${uniq}"]`, {
            closingSelector: `[data-dialog-close="${uniq}"]`,
            backdropSelector: `[data-dialog="${uniq}"]`,
            enableAutoFocus: false,
            onOpen: () => {
                setTimeout(() => this.focusFirstInput(), 0);
            },
            onClose: () => {
                setTimeout(() => this.handleClose(), 0);
            }
        });

        this.element.querySelectorAll("button[data-action]").forEach((button) => {
            button.addEventListener("click", (ev) => {
                ev.preventDefault();
                this.action = button.dataset.action;
                this.close();
            });
        });
    }

    toggle(currentValues = {}) {
        return new Promise((resolve) => {
            if (!this.sourceCodeEditor) {
                const sourceCodeContentElement = document.getElementById(this.editorId);
                this.sourceCodeEditor = edit(sourceCodeContentElement, {
                    enableBasicAutocompletion: true,
                    enableLiveAutocompletion: true
                });
                this.sourceCodeEditor.session.setMode("ace/mode/html");
            }
            this.sourceCodeEditor.session.setValue(currentValues.content);

            this.callback = resolve;
            this.action = null;

            this.editor.commands.toggleDialog(true);

            this.dialog.open();
        })
    }

    getEditorValue() {
        return this.sourceCodeEditor.getValue();
    }

    close() {
        this.dialog.close();
    }

    destroy() {
        this.dialog.destroy();
        this.element.remove();
        Reflect.deleteProperty(this, "dialog");
    }

    /**
     * This is fired when the dialog is actually closed. The `close()` method only
     * initiates the closing of the dialog.
     *
     * @returns {void}
     */
    handleClose() {
        this.editor.chain().toggleDialog(false).focus(null, { scrollIntoView: false }).run();

        if (this.callback) {
            this.callback(this.action);
            this.callback = null;
        }
        if (this.action) {
            this.action = null;
        }

        this.destroy();
    }

    focusFirstInput() {
        const firstInput = this.element.querySelector("input, select, textarea");
        if (firstInput) {
            firstInput.focus();
        }
    }
}
