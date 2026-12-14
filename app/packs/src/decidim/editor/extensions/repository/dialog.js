import Dialog from "a11y-dialog-component";

import {getDictionary} from "src/decidim/refactor/moved/i18n";
import {withAdminLocale} from "src/decidim/locale_path";

export default class RepositoryDialog {
    constructor(editor, opts = {}) {
        this.editor = editor;
        this.element = document.createElement("div");
        this.element.dataset.dialog = `${Math.random().toString(36).slice(2)}`;
        const content = opts.content || '';
        const folders = opts.foldersJson.folders || '';
        
        let foldersData = [];
        if (folders) {
            try {
                foldersData = typeof folders === 'string' ? JSON.parse(folders) : folders;
            } catch (e) {
                console.warn('Invalid foldersJson provided to RepositoryDialog', e);
            }
        }
        this.currentFolder = null;

        const i18n = getDictionary("editor.inputDialog");
        const i18nRepository = getDictionary("editor.repositoryDialog");

        const uniq = this.element.dataset.dialog;
        this.element.innerHTML = `
      <div id="${uniq}-content">
        <button type="button" data-dialog-close="${uniq}" data-dialog-closable="" aria-label="${i18n.close}">&times</button>
        <h3 class="bolded-text-color mb-6">
            ${i18nRepository.title}
        </h3>
        <div data-dialog-container>
          <form class="form-defaults form">
            <div class="form__wrapper gap-0 pt-0 pb-4">
              ${content}
            </div>
            <input type="submit" hidden>
          </form>
        </div>
        <div data-dialog-actions>
          <button type="button" class="button button__sm md:button__lg button__transparent-secondary" data-action="cancel">${i18n["buttons.cancel"]}</button>
        </div>
      </div>
    `;
        document.body.appendChild(this.element);
        // Render folders (if any) above the files list
        if (Array.isArray(foldersData) && foldersData.length > 0) {
            const wrapper = this.element.querySelector(".form__wrapper");
            if (wrapper) {
                const foldersHtml = `
                  <ul class="folders-list grid grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-4 max-h-[400px] overflow-x-auto">
                    ${foldersData.map((folder) => {
                        const folderId = (folder && (folder.id || folder.uuid || folder.slug || folder.path || folder.key)) || '';
                        const folderName = (folder && (folder.name || folder.title || folder.label || folder.slug || folder.path || folderId)) || 'Folder';
                        return `
                          <li class="flex flex-col">
                            <a class="editor-folder-item max-w-full border border-neutral-50 rounded bg-neutral-25 flex-grow cursor-pointer hover:outline-primary-400 grid-rows-[1fr_auto] break-words" data-folder-id="${String(folderId)}" data-folder-name="${String(folderName)}" href="">
                              <div class="flex items-center p-4"><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="currentColor" style="height: 16px; width: 16px; margin-right: 0.25em; flex-shrink: 0;"><path d="M4 5V19H20V7H11.5858L9.58579 5H4ZM12.4142 5H21C21.5523 5 22 5.44772 22 6V20C22 20.5523 21.5523 21 21 21H3C2.44772 21 2 20.5523 2 20V4C2 3.44772 2.44772 3 3 3H10.4142L12.4142 5Z"></path></svg><p class="line-clamp-1">${String(folderName)}</p></div>
                            </a>
                          </li>
                        `;
                    }).join('')}
                  </ul>
                <span class="block h-px bg-neutral-100 my-4"></span>
                <h2 class="text-lg font-medium mb-4">${i18nRepository.files_without_folder}</h2>
                `;
                wrapper.insertAdjacentHTML('afterbegin', foldersHtml);
                // Save the initial state (folders + files list) for resets
                this.initialWrapperHTML = wrapper.innerHTML;
            }
        }
        this.filesList = this.element.querySelector(".files-list")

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

        this.handleFileListUpdateEvent = this.handleFileListUpdateEvent.bind(this);
        this.handleFileItemClickEvent = this.handleFileItemClickEvent.bind(this);
        document.addEventListener('ajax:loaded', this.handleFileListUpdateEvent);
        if (this.filesList) {
            this.filesList.addEventListener('click', this.handleFileItemClickEvent);
        }

        // Folder click handling (for now, just console.log on click)
        this.foldersList = this.element.querySelector('.folders-list');
        if (this.foldersList) {
            this.handleFolderItemClickEvent = this.handleFolderItemClickEvent?.bind(this) || ((event) => this._handleFolderItemClickEvent(event));
            this.foldersList.addEventListener('click', this.handleFolderItemClickEvent);
        }

        // Back button to return to the root (folders + files)
        this._ensureBackButton();
        this._showBackButton(false);

        this.element.querySelectorAll("button[data-action]").forEach((button) => {
            button.addEventListener("click", (ev) => {
                ev.preventDefault();
                this.action = button.dataset.action;
                this.close();
            });
        });
    }

    handleFileItemClickEvent(event) {
        event.preventDefault();
        this.activeElement = event.target.closest('.editor-file-item')
        this.editor.commands.insertFile(this.activeElement);
        this.close();
    }

    handleFileListUpdateEvent(event) {
        const currentFilesList = this.element.querySelector(".files-list");
        if (!currentFilesList) return;

        // Remove any existing pagination elements
        const existingPagination = this.element.querySelector("nav[aria-label]");
        if (existingPagination) {
            existingPagination.remove();
        }

        // Replace the files list and add the new pagination
        currentFilesList.outerHTML = event.detail;
        this.filesList = this.element.querySelector(".files-list");
        if (this.filesList) {
            this.filesList.addEventListener('click', this.handleFileItemClickEvent);
        }
    }

    async _handleFolderItemClickEvent(event) {
        event.preventDefault();
        const target = event.target.closest('.editor-folder-item');
        if (!target) return;
        const folderId = target.dataset.folderId;
        const folderName = target.dataset.folderName;
        this.currentFolder = folderId || null;
        const filesList = await this.fetchFilesList(folderId);
        const wrapper = this.element.querySelector(".form__wrapper");
        
        // Create folder name heading
        let folderHeading = '';
        if (folderName) {
            folderHeading = `<h3 class="h5 mb-4 underline">${folderName}</h3>`;
        }
        
        wrapper.innerHTML = folderHeading + filesList;
        this.filesList = this.element.querySelector(".files-list");
        if (this.filesList) {
            this.filesList.addEventListener('click', this.handleFileItemClickEvent);
        }
        this._showBackButton(!!this.currentFolder);
    }

    toggle(currentValues = {}) {
        return new Promise((resolve) => {
            this.element.querySelectorAll("[data-input]").forEach((wrapper) => {
                const input = wrapper.querySelector("input, select");
                const currentValue = currentValues[wrapper.dataset.input];
                if (currentValue) {
                    input.value = currentValue;
                } else {
                    input.value = "";
                }
            });

            this.callback = resolve;
            this.action = null;

            this.editor.commands.toggleDialog(true);

            this.dialog.open();
        })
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
        document.removeEventListener('ajax:loaded', this.handleFileListUpdateEvent);
        this.element.querySelector(".files-list").removeEventListener('click', this.handleFileItemClickEvent)
        if (this.foldersList && this.handleFolderItemClickEvent) {
            this.foldersList.removeEventListener('click', this.handleFolderItemClickEvent);
        }
        if (this.backButton && this.handleBackButtonClickEvent) {
            this.backButton.removeEventListener('click', this.handleBackButtonClickEvent);
        }
        this.editor.chain().toggleDialog(false).focus(null, {scrollIntoView: false}).run();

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
        const firstInput = this.element.querySelector("input, select");
        if (firstInput) {
            firstInput.focus();
        }
    }

    getValue(key = "default") {
        const wrapper = this.element.querySelector(`[data-input="${key}"]`);
        if (!wrapper) {
            return null;
        }

        const input = wrapper.querySelector("input, select");
        if (input) {
            return input.value;
        }

        return null;
    }

    async fetchFilesList(folder_id = 0) {
        const url = new URL(location.origin + withAdminLocale("/admin/repository/files/files_list"))
        url.searchParams.append('folder_request_id', folder_id)
        const response = await fetch(url)
        const data = await response.text()
        return data
    }

    _ensureBackButton() {
        const actions = this.element.querySelector('[data-dialog-actions]');
        if (!actions) return;
        this.backButton = actions.querySelector('.button__back-folder');
        if (!this.backButton) {
            const back = document.createElement('button');
            back.type = 'button';
            back.className = 'button button__sm md:button__lg button__transparent-secondary button__back-folder';
            back.textContent = '↩';
            back.title = 'Back';
            actions.insertBefore(back, actions.firstChild);
            this.backButton = back;
        }
        this.handleBackButtonClickEvent = this._handleBackButtonClick.bind(this);
        this.backButton.addEventListener('click', this.handleBackButtonClickEvent);
    }

    _showBackButton(visible) {
        if (!this.backButton) return;
        this.backButton.style.display = visible ? '' : 'none';
    }

    _handleBackButtonClick(event) {
        event.preventDefault();
        // Reset to root view: folders + initial files content
        this.currentFolder = null;
        const wrapper = this.element.querySelector('.form__wrapper');
        if (this.initialWrapperHTML) {
            wrapper.innerHTML = this.initialWrapperHTML;
        }
        // Re-bind folder and file listeners
        this.foldersList = this.element.querySelector('.folders-list');
        if (this.foldersList) {
            this.handleFolderItemClickEvent = this.handleFolderItemClickEvent?.bind(this) || ((event) => this._handleFolderItemClickEvent(event));
            this.foldersList.addEventListener('click', this.handleFolderItemClickEvent);
        }
        this.filesList = this.element.querySelector('.files-list');
        if (this.filesList) {
            this.filesList.addEventListener('click', this.handleFileItemClickEvent);
        }
        this._showBackButton(false);
    }
}
