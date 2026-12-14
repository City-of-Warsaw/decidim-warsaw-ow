import createDynamicFields from "src/decidim/admin/dynamic_fields.component"
import { getDictionary } from "src/decidim/refactor/moved/i18n";
import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';

$(() => {
    const applicationForm = document.getElementById('application-form');
    const messages = getDictionary("knownLanguages");
    const live = document.getElementById('langLive');
    createFormSubmitGuard(applicationForm, { formActionsRoot: '.form-actions' });

    function announce(msg) {
        live.textContent = '';
        requestAnimationFrame(() => { live.textContent = msg; });
    }

    createDynamicFields({
        placeholderId: 'language-id',
        wrapperSelector: '.offer__languages',
        fieldSelector: '.offer__languages-list-item',
        containerSelector: ".offer__languages-list",
        addFieldButtonSelector: "#add-language-btn",
        removeFieldButtonSelector: ".remove-language-btn",
        onAddField: (field) => {
            announce(messages.languageRowAdded);
            const firstSelectElement = field[0].querySelector('select');
            firstSelectElement.focus();
        },
        onRemoveField: (field) => {
            $(field).find('select').each((index, item) => item.setAttribute('data-abide-ignore', ''));
            announce(messages.languageRowRemoved);
            field.remove();
        }
    });
})
