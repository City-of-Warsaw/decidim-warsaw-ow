import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';

window.addEventListener('DOMContentLoaded', () => {
  const newsForm = document.getElementById('news-form');
  createFormSubmitGuard(newsForm, { formActionsRoot: '.form-actions' });
});