import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';

$(() => {
    const applicationForm = document.getElementById('application-form');
    createFormSubmitGuard(applicationForm, { formActionsRoot: '.form-actions' });
})
