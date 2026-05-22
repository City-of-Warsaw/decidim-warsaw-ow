import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';

$(() => {
    const form = document.getElementById('offer-tag-form');

    createFormSubmitGuard(form, { formActionsRoot: '.form-actions' });
})
