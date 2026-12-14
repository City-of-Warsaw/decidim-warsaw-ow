import {Node} from "@tiptap/core";
import RepositoryDialog from "./dialog";
import {withAdminLocale} from "src/decidim/locale_path";

const Repository = Node.create({
    name: "repository",
    addCommands() {
        return {
            insertFile:
                    (element) =>
                            ({commands}) => {
                                const type = element.dataset.type;
                                let html = '';
                                if (type === 'image') {
                                    html = createImageElement(element, getEditorActiveLocale(this.editor)).outerHTML;
                                } else if (type === 'video') {
                                    html = createVideoElement(element).outerHTML;
                                } else {
                                    html = creteLinkElement(element).outerHTML;
                                }
                                return commands.insertContent(html)
                            },
            insertFileDialog: () => async ({dispatch}) => {
                if (dispatch) {

                    const filesList = await fetchFilesList();
                    const foldersJson = await fetchFolderList();
                    const repositoryDialog = new RepositoryDialog(this.editor, {content: filesList, foldersJson: foldersJson});
                    getEditorActiveLocale(this.editor);

                    await repositoryDialog.toggle();
                }

                return true;
            }
        };
    }
})

function getEditorActiveLocale(editor) {
    const activeTabPanel = editor.options.element.closest('.tabs-panel');
    if (!activeTabPanel) {
        return;
    }
    const editorContainer = editor.options.element.closest('.editor');
    const fieldName = activeTabPanel.ariaLabelledByElements[0].closest('.label--tabs').querySelector(
            'label').getAttribute('for');
    return editorContainer.id.replace(fieldName, '').replace('_', '');
}

function createImageElement(element, locale) {
    const imageWrapper = document.createElement('div');
    imageWrapper.classList.add('editor-content-image');
    imageWrapper.setAttribute('data-image', '');
    const figureElement = document.createElement('figure')
    const captionElement = document.createElement('figcaption');
    const imageElement = document.createElement('img');
    imageElement.src = element.dataset.url;

    if (element.dataset.alt) {
        const alt = JSON.parse(element.dataset.alt);
        imageElement.alt = alt[locale] || alt;
    }

    if (element.dataset.author) {
        figureElement.append(imageElement, captionElement);
        imageWrapper.appendChild(figureElement);
    } else {
        imageWrapper.appendChild(imageElement);
    }

    return imageWrapper
}

function createVideoElement(element) {
    const figureElement = document.createElement('figure');
    figureElement.setAttribute('data-internal-video-embed', '');

    const videoElement = document.createElement('video');
    videoElement.setAttribute('preload', 'metadata');
    videoElement.src = element.dataset.url

    figureElement.appendChild(videoElement);
    return figureElement;
}

function creteLinkElement(element) {
    const linkElement = document.createElement('a');
    linkElement.href = element.dataset.url;
    linkElement.innerText = element.dataset.title || element.dataset.filename || element.dataset.url;

    return linkElement;
}

function fetchFilesList(folder_id = 0) {
    const url = new URL(location.origin + withAdminLocale("/admin/repository/files/files_list"))
    url.searchParams.append('folder_request_id', folder_id)
    return fetch(url).then(response => response.text())
}

function fetchFolderList() {
    const url = new URL(location.origin + withAdminLocale("/admin/repository/folders/folder_list"))
    url.searchParams.append('format', 'json')
    return fetch(url).then(response => response.json())
}

export default Repository
