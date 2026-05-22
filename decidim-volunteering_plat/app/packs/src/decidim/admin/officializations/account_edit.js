import createDynamicFields from "src/decidim/admin/dynamic_fields.component"

$(() => {
    createDynamicFields({
        placeholderId: "language-id",
        wrapperSelector: '.user-languages',
        containerSelector: ".user-languages-list",
        fieldSelector: '.user-language',
        addFieldButtonSelector: ".add-language",
        removeFieldButtonSelector: ".remove-language",
        onAddField: (element) => {
        },
        onRemoveField: () => {
        },
        onMoveUpField: () => {
        },
        onMoveDownField: () => {
        }
    });
});
