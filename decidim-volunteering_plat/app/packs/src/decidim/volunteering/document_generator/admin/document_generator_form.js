import createDocumentGeneratorEditor from 'src/decidim/volunteering/document_generator/admin/editor/document_generator_editor'
import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';

$(() => {
    const form = document.getElementById('document-generator-form');
    document.querySelectorAll(".editor-container")
    .forEach((container) => createDocumentGeneratorEditor(container));

    createFormSubmitGuard(form, { formActionsRoot: '.form-actions' })
});
