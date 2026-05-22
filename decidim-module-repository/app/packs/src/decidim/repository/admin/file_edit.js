import FilerobotImageEditor from 'filerobot-image-editor';

$(async () => {

    const fileForm = document.getElementById('file-form');
    const saveAsCopySubmitButton = document.getElementById('save-as-copy-submit');
    const updateSubmitButton = document.getElementById('update-submit');
    const submitForActionHiddenInput = document.querySelector('input[name="submit_for_action"]');
    const fileInput = document.getElementById('file_file');

    if (saveAsCopySubmitButton) {
        saveAsCopySubmitButton.addEventListener('click', event => handleFormSubmit(event, saveAsCopySubmitButton.value), { once: true, capture: true })
    }

    if (fileInput) {
        updateSubmitButton.addEventListener('click', event => handleFormSubmit(event, updateSubmitButton.value), { once: true, capture: true })
    }

    const fileImageEditor = await initializeImageEditor();

    async function handleFormSubmit(event, submitAction) {
        event.preventDefault();
        event.stopPropagation();
        await updateFileInput(await fileImageEditor.getCurrentImgData().imageData)
        submitForActionHiddenInput.value = submitAction;
        fileForm.submit();
    }

    async function updateFileInput(editedImageObject) {
        return new Promise(resolve => {
            editedImageObject.imageCanvas.toBlob(blob => {
                if (!blob) {
                    return;
                }

                const file = new File([blob], editedImageObject.fullName, {
                    type: editedImageObject.mimeType
                });

                const dataTransfer = new DataTransfer();
                dataTransfer.items.add(file);
                fileInput.files = dataTransfer.files;
                resolve();
            })
        })

    }

    async function initializeImageEditor() {
        const editorRootElement = document.getElementById("editor_container");

        if (!editorRootElement) {
            return;
        }

        const {TABS} = FilerobotImageEditor;
        const config = {
            source: editorRootElement.getAttribute('data-file-url'),
            onBeforeSave: () => false,
            translations: await importEditorTranslations(),
            useBackendTranslations: false,
            Rotate: {angle: 90, componentType: 'slider'},
            Crop: {
                presetsItems: [
                    {
                        titleKey: 'classicTv',
                        descriptionKey: '4:3',
                        ratio: 4 / 3,
                    },
                    {
                        titleKey: 'cinemascope',
                        descriptionKey: '21:9',
                        ratio: 21 / 9,
                    },
                ],
            },
            avoidChangesNotSavedAlertOnLeave: true,
            tabsIds: [TABS.ADJUST, TABS.RESIZE],
            defaultTabId: null,
            defaultToolId: null,
            disableZooming: true,
            removeSaveButton: true
        };

        const filerobotImageEditor = new FilerobotImageEditor(
                document.querySelector('#editor_container'),
                config
        );

        filerobotImageEditor.render();

        return filerobotImageEditor;
    }

    async function importEditorTranslations() {
        const locale = document.documentElement.lang;
        try {
            return await import(`./filerobot-image-editor.${locale}.js`).then(module => module.default)
        } catch {
            return await import('react-filerobot-image-editor/lib/context/defaultTranslations.js').then(module => module.default)
        }
    }
});
